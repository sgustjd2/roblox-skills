---
name: roblox-inventory-system
description: "로블록스 커스텀 인벤토리 제작: 아이템 목록 데이터, 줍기, 겹치기·용량, 장착 슬롯, 버리기, 저장, 인벤토리 창·검색·분류, 기본 핫바 숨기기. inventory, backpack, hotbar, equip, stack, item data, DataStore, UIGridLayout, Tool"
---
# 인벤토리

## 언제 쓰나
- 아이템을 모아 보관하고, 창에서 보고, 장착하고, 다음 접속까지 유지할 때.
- Tool 몇 개를 손에 드는 정도면 기본 Backpack으로 충분하다. 이 스킬을 쓰지 않는다.
- 관련: 저장 `roblox-data-progression`의 `PlayerData`(여기서 그대로 쓴다), 요청 검증 `roblox-security`의 `Guard`, 창 만들기 `roblox-gui-ui`, Tool 지급·리스폰 `roblox-character-systems`, 유료 아이템 `roblox-monetization`.

## 구조
| 위치 (Rojo) | 내용 |
|---|---|
| `src/shared/Items.luau` | 공개 아이템 정보: 이름, 설명, 종류, 슬롯, 겹치기 한도, 아이콘 |
| `src/server/Inventory.luau` | 추가·제거·장착의 유일한 통로 |
| `src/server/PlayerData.luau` | 저장 테이블 (`inventory`, `equipped`) |
| `ServerStorage.ItemTools` | 아이템 ID와 같은 이름의 Tool 원본. Studio에서 만들며 현재 `default.project.json`에 매핑이 없으므로 git에 남기려면 매핑을 추가한다 |
| `src/client/InventoryGui.client.luau` | 표시와 요청만 |

저장 형태는 `inventory = { wood = 12, lantern = 1 }`, `equipped = { primary = "lantern" }`. 이름·설명·가격은 저장하지 않고 ID만 저장한다. 강화 수치처럼 개체마다 값이 다르면 `{ [고유ID] = { id = "sword", level = 3 } }`로 바꾼다. ID는 출시 후 바꾸지 않는다.

## 작업 순서
1. `Items.luau`에 아이템을 적는다. 장착 가능한 것만 `slot`을 준다.
2. `PlayerData`의 `DEFAULT`에 `inventory = {}, equipped = {}`를 추가한다. 이 표는 얕은 복사이므로 `onAdded`의 `data.codes, data.receipts = {}, {}` 옆에 `data.inventory, data.equipped = {}, {}`도 추가한다. 빠지면 모든 플레이어가 같은 표를 공유한다.
3. Tool 원본은 `CanBeDropped = false`로 `ServerStorage.ItemTools`에 둔다.
4. 서버 모듈 → 줍기 → 창 순서로 붙이고 단계마다 Play로 확인한다.

## 코드 패턴 (직접 작성, Studio 실행은 하지 않음)

### 아이템 목록 — `src/shared/Items.luau`
```lua
return {
	wood = { name = "나무", desc = "불을 피울 때 쓴다.", kind = "resource", maxStack = 50, icon = "" },
	lantern = { name = "손전등", desc = "어두운 곳을 비춘다.", kind = "tool", slot = "primary", maxStack = 1, icon = "" },
}
```

### 서버 — `src/server/Inventory.luau`
```lua
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Items = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Items"))
local PlayerData = require(script.Parent.PlayerData)
local Guard = require(script.Parent.Guard)

local CAPACITY = 15 -- 아이템 종류 수
local Inventory = {}

local changed = Instance.new("RemoteEvent")
changed.Name = "InventoryChanged"
changed.Parent = ReplicatedStorage
local request = Instance.new("RemoteFunction")
request.Name = "InventoryRequest"

local function snapshot(player)
	local d = PlayerData.get(player)
	return d and { items = d.inventory, equipped = d.equipped, capacity = CAPACITY }
end

local function push(player)
	local state = snapshot(player)
	if state then changed:FireClient(player, state) end
end

-- 실제 Tool을 equipped와 일치시킨다. 남는 것·중복은 지우고 빠진 것만 만든다.
local function syncTools(player)
	local d = PlayerData.get(player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not d or not backpack then return end
	local missing = {}
	for _, id in d.equipped do missing[id] = true end
	for _, container in { backpack, player.Character } do
		for _, tool in container:GetChildren() do
			local id = tool:IsA("Tool") and tool:GetAttribute("InventoryItem")
			if id then
				if missing[id] then missing[id] = nil else tool:Destroy() end
			end
		end
	end
	for id in missing do
		local template = ServerStorage.ItemTools:FindFirstChild(id)
		if template then
			local tool = template:Clone()
			tool:SetAttribute("InventoryItem", id)
			tool.Parent = backpack
		else
			warn("[Inventory] Tool 원본 없음:", id)
		end
	end
end

function Inventory.add(player, id, amount): (boolean, string?)
	local d, item = PlayerData.get(player), Items[id]
	if not d or not item or not Guard.integer(amount, 1, 1e6) then return false, "invalid" end
	local have, kinds = d.inventory[id] or 0, 0
	for _ in d.inventory do kinds += 1 end
	if have == 0 and kinds >= CAPACITY then return false, "full" end
	if have + amount > item.maxStack then return false, "stack_full" end
	d.inventory[id] = have + amount
	push(player)
	return true
end

function Inventory.remove(player, id, amount): boolean
	local d = PlayerData.get(player)
	local have = d and d.inventory[id] or 0
	if not Guard.integer(amount, 1, have) then return false end
	d.inventory[id] = if have > amount then have - amount else nil
	if not d.inventory[id] then
		for slot, equipped in d.equipped do
			if equipped == id then d.equipped[slot] = nil end
		end
		syncTools(player)
	end
	push(player)
	return true
end

function Inventory.equip(player, id): boolean
	local d, item = PlayerData.get(player), Items[id]
	if not d or not item or not item.slot or not d.inventory[id] then return false end
	-- 이미 끼고 있으면 해제, 아니면 같은 슬롯을 교체
	d.equipped[item.slot] = if d.equipped[item.slot] == id then nil else id
	syncTools(player)
	push(player)
	return true
end

request.OnServerInvoke = function(player, action, id)
	if not Guard.allow(player, "inventory", 5, 10) then return { ok = false, code = "rate_limited" } end
	if action == "Get" then
		return { ok = true, state = snapshot(player) } -- 아직 로드 전이면 state는 nil
	end
	if type(id) ~= "string" then return { ok = false, code = "invalid" } end
	if action == "Equip" then return { ok = Inventory.equip(player, id) } end
	if action == "Discard" then return { ok = Inventory.remove(player, id, 1) } end
	return { ok = false, code = "invalid" }
end
request.Parent = ReplicatedStorage

local function onPlayer(player)
	player.CharacterAdded:Connect(function()
		player:WaitForChild("Backpack", 10)
		syncTools(player)
	end)
	while player.Parent and not PlayerData.get(player) do task.wait(0.1) end -- 로드 대기
	syncTools(player)
	push(player)
end
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do task.spawn(onPlayer, player) end

return Inventory
```
장착·버리기는 서버가 보유를 다시 확인한다. 추가(`add`) 요청을 받는 리모트는 만들지 않는다. 획득은 서버가 아는 사건(줍기, 처치, 구매)에서만 호출한다. 어떤 서버 Script든 한 번은 `require`해야 동작한다.

### 줍기 — 서버 Script
```lua
local Inventory = require(script.Parent.Inventory)
for _, prop in workspace:WaitForChild("Pickups"):GetChildren() do -- Attribute ItemId, 자식 ProximityPrompt
	prop.ProximityPrompt.Triggered:Connect(function(player)
		if prop.Parent and Inventory.add(player, prop:GetAttribute("ItemId"), 1) then
			prop:Destroy() -- 성공했을 때만 제거. add가 yield하지 않아 두 명이 동시에 얻지 못한다
		end
	end)
end
```

### 창 — LocalScript `src/client/InventoryGui.client.luau`
전제: `ScreenGui(ResetOnSpawn=false) > Window(Frame) > Search(TextBox), Capacity(TextLabel), Grid(ScrollingFrame, AutomaticCanvasSize=Y) > UIGridLayout`. 예시 프로젝트는 StarterGui 매핑이 없어 GUI를 `Ui.create`로 코드에서 만든다. 아래의 `window`는 그렇게 만든 Frame이다.
```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Items = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Items"))
local request = ReplicatedStorage:WaitForChild("InventoryRequest")
local changed = ReplicatedStorage:WaitForChild("InventoryChanged")
local state, kind = nil, nil -- kind: nil=전체, "resource", "tool"

local function render()
	if not state then return end
	for _, child in window.Grid:GetChildren() do
		if child:IsA("GuiButton") then child:Destroy() end
	end
	local query, kinds = string.lower(window.Search.Text), 0
	for id, count in state.items do
		kinds += 1
		local item = Items[id]
		if not item or (kind and item.kind ~= kind) then continue end
		if not string.find(string.lower(item.name), query, 1, true) then continue end
		local equipped = item.slot and state.equipped[item.slot] == id
		local button = Instance.new("TextButton")
		button.Name = id
		button.Text = `{item.name} x{count}{if equipped then "\n장착 중" else ""}`
		button.TextWrapped = true
		button.Parent = window.Grid
		button.Activated:Connect(function()
			if item.slot then request:InvokeServer("Equip", id) end
		end)
	end
	window.Capacity.Text = `{kinds} / {state.capacity}`
end

changed.OnClientEvent:Connect(function(newState) state = newState render() end)
window.Search:GetPropertyChangedSignal("Text"):Connect(render)
local ok, response = pcall(request.InvokeServer, request, "Get")
if ok and response.state then state = response.state render() end
```
- 바뀔 때마다 전부 다시 그린다. 칸이 15개라 충분하다. 수백 칸이면 바뀐 칸만 고친다.
- 칸은 44px 이상, 장착 여부는 색과 글자를 함께 쓴다. 3D 미리보기는 `ViewportFrame`, 아이콘 이미지가 더 가볍다 (보강).
- 버리기는 되돌릴 수 없으므로 확인 단계를 둔다. 버리기 모드를 켰다면 새 아이템을 주웠을 때 모드를 끈다.
- 자체 핫바를 만들 때만 `StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)`로 기본 핫바를 숨긴다. 숨기면 숫자키·모바일 버튼·드래그 정렬을 직접 만들어야 한다. 손에 들기는 LocalScript의 `Humanoid:EquipTool(tool)`.

## 함정
- **클라이언트가 "이 아이템 넣어 줘"를 보내는 구조**: 아무 이름이나 보내 얻을 수 있다. 줍기·용량 검사까지 서버에서 끝낸다.
- **로드 실패를 빈 인벤토리로 처리하고 저장**: 아이템이 모두 사라진다. `PlayerData`는 실패한 세션을 저장하지 않는다. 거래·서버 간 이동이 있으면 세션 잠금도 필요하다.
- 플레이어 **이름**을 키로 쓰면 이름 변경 때 잃는다. `UserId`를 쓴다.
- 전원의 인벤토리를 ReplicatedStorage 폴더에 두면 다른 사람도 볼 수 있다. 본인에게만 `FireClient`.
- 장착 해제 때 같은 슬롯의 옛 Tool을 지우지 않으면 무기가 겹친다. `syncTools` 하나로 맞춘다.
- 삭제한 아이템 ID가 저장 데이터에 남아 있으면 화면에서 건너뛴다. 용량에는 계속 포함되므로 정리하려면 로드 때 이전 처리를 한다.
- 무작위 획득을 유료로 팔면 확률 공개 의무가 있다(`roblox-monetization`).

## 영상 방식과 현재 방식 차이
| 영상 방식 | 현재 방식 |
|---|---|
| 줍기 → 클라이언트 → 서버에 이름 전송 | 서버의 `Triggered`에서 바로 추가 |
| JSON 문자열로 바꿔 저장 | 표를 그대로 저장. 값 한도는 키당 4,194,304자 |
| 아이템마다 Folder·Value·Tool 사본을 만들어 관리 | 표 하나가 원본, 화면과 Tool은 결과물 |
| 슬롯 3개를 같은 코드로 복사 | `equipped[item.slot]` 하나로 처리 |
| 툴박스의 인벤토리 모델 | 구조 참고만. 넣기 전 스크립트 점검 |

## 검증 (Studio Play)
1. 줍기 → 창과 `n / 15` 갱신. 15종에서 새 종류를 줍지 못하고, 프롭이 남는다.
2. 장착 → Tool 하나. 같은 슬롯 교체 → 이전 Tool 삭제. 사망 후 리스폰 → 장착 Tool 하나만 다시 생긴다.
3. 버리기로 0개 → 장착도 풀린다.
4. 종료 후 다시 Play → 보유·장착 유지. API 접근을 끄고 Play → 기존 저장이 지워지지 않는다.
5. 2명 테스트: 같은 물건을 동시에 주워도 한 명만 얻고, 서로의 목록이 섞이지 않는다.
6. 클라이언트 명령줄에서 `game.ReplicatedStorage.InventoryRequest:InvokeServer("Equip", "없는것")` → `ok=false`.
7. 검색창에 `%`, `[`를 넣어도 오류가 없다.

## 출처 (✔ 화면 확인)
- ✔ 초보용 인벤토리: 서버 보유 확인 (Im Stuff Studios) https://youtu.be/3UC3ZYGB5Bw
- ✔ 저장·정렬·검색·슬롯·버리기 (PokeCedGo) https://youtu.be/xt5XiGUd8w0
- ✔ 핫바형 커스텀 인벤토리 설정, `amount` 속성 (Supdoggy 2) https://youtu.be/yDRLf05xtDs
- ✔ 모듈형 인벤토리: 아이템 데이터·추가·변경·제거 (ArTheDev) https://youtu.be/RDjsR4iIRlg
- 공식 (2026-12-22 확인): https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits , https://create.roblox.com/docs/players/tools
