---
name: roblox-placement-system
description: "로블록스 설치·건축 시스템: 가구/블록 그리드 배치, 고스트 미리보기, 회전, 철거, 플롯(땅) 배정, 서버 검증, 배치 저장·불러오기. keywords: placement system, grid snap, ghost preview, plot, furniture, building, Bloxburg, Build a Boat"
---
# 그리드 배치 시스템

## 언제 쓰나
- 플레이어가 자기 땅에 가구·블록을 놓고, 돌리고, 치우고, 다음 접속에도 유지하는 게임.
- 관련: `roblox-data-progression`(저장, `PlayerData` 모듈을 여기서 그대로 씀), `roblox-tower-defense`(전투 유닛 배치), `roblox-tycoon-simulator`(정해진 자리에 나타나는 구매 버튼 방식), `roblox-gui-ui`(메뉴), `roblox-3d-assets`(모델), `roblox-security`(원격 요청 검증).
- 클라이언트 미리보기, 블록 쌓기(3D), 자가 점검 코드: [reference.md](reference.md)

## 먼저 정할 것
| 질문 | 평면 가구형 (기본, 아래 코드) | 블록 쌓기형 (reference.md) |
|---|---|---|
| 위치 | 플롯 바닥 위 칸 (x, z) | 칸 (x, y, z), 맞은 면의 Normal 방향 옆칸 |
| 크기 | 물건마다 1x1, 2x1 등 | 전부 같은 정육면체 |
| 예 | 집 꾸미기 | 보물선, 배드워즈 |

저장·통신은 월드 좌표가 아니라 **플롯 기준 칸 번호와 회전(0~3)** 으로 한다. 플롯이 다른 위치나 90도 돌아간 방향이어도 배치가 그대로 재현되고, 서버가 정수 범위만 검사하면 된다.

## 작업 순서 (Studio)
1. **플롯**: Workspace에 Folder `Plots`, 그 안에 Part `PlotA`. Anchored, Size `48, 1, 48`. 가로세로는 칸 크기(4)의 배수로. 안에 Folder `PlacedItems`.
2. 플롯 윗면에 Texture `Grid`: `StudsPerTileU/V = 4`, 평소 `Transparency = 1`, 배치 모드에서만 클라이언트가 보이게 한다.
3. 주인 이름표: 플롯에 Attachment(위치 `0, 9, 24`) > BillboardGui > TextLabel. 글자는 서버가 바꾼다.
4. 플롯을 복제해 옮긴다. 하나는 90도 돌려 두면 상대 좌표 오류를 바로 잡을 수 있다. 플롯 수는 최대 인원보다 넉넉하게(B Ricey는 4개 이상 여유 권장).
5. **가구 모델**: ReplicatedStorage > Folder `Furniture` > Model(이름 = 저장되는 id, 바꾸지 말 것).
   - 자식 Part `Hitbox`: 바닥 크기를 4, 8, 12처럼 칸의 배수로, 높이는 메시에 맞춤. `Transparency = 1`, `CanCollide = false`, Anchored. Align Tool로 메시 중앙에 맞춘다. Model의 **PrimaryPart = Hitbox**, PivotOffset은 0.
   - 나머지 파트도 전부 Anchored.
   - Attribute: `DisplayName`(string), `Icon`(string), `Order`(number), `Price`(number, 보강). 메뉴 버튼은 이 값으로 자동 생성한다.
6. `roblox-data-progression`의 PlayerData를 `src/server/PlayerData.luau`에 둔다. DEFAULT는 고치지 않아도 된다(아래 서버가 `data.plot`을 만든다).
7. 코드 배치(Rojo): `src/shared/PlacementGrid.luau`, `src/server/PlotService.server.luau`, `src/client/Placement.client.luau`. `Plots`, `Furniture`, GUI는 Studio에서 만들어 place 파일에 둔다.

## 코드 패턴

### 공유 그리드 (ModuleScript, `src/shared/PlacementGrid.luau`)
클라이언트 미리보기와 서버 판정이 같은 함수를 쓴다.
```lua
local Grid = { CELL = 4 }
local CELL = Grid.CELL

local function isInt(n) return type(n) == "number" and n % 1 == 0 end -- NaN, inf도 걸러진다

function Grid.validRequest(x, z, rot)
	return isInt(x) and isInt(z) and isInt(rot) and rot >= 0 and rot <= 3
end

-- 차지하는 칸 수. 90도, 270도면 가로세로가 바뀐다
function Grid.footprint(template: Model, rot: number): (number, number)
	local size = (template.PrimaryPart :: BasePart).Size
	local w, d = math.round(size.X / CELL), math.round(size.Z / CELL)
	if rot % 2 == 1 then return d, w end
	return w, d
end

-- x, z는 물건이 차지하는 칸 중 가장 작은 번호(0부터)
function Grid.toCFrame(plot: BasePart, template: Model, x, z, rot): CFrame
	local w, d = Grid.footprint(template, rot)
	local hitbox = template.PrimaryPart :: BasePart
	return plot.CFrame
		* CFrame.new(
			(x + w / 2) * CELL - plot.Size.X / 2,
			(plot.Size.Y + hitbox.Size.Y) / 2,
			(z + d / 2) * CELL - plot.Size.Z / 2
		)
		* CFrame.Angles(0, rot * math.pi / 2, 0)
end

function Grid.fromWorld(plot: BasePart, template: Model, rot, world: Vector3): (number, number)
	local w, d = Grid.footprint(template, rot)
	local p = plot.CFrame:PointToObjectSpace(world)
	local cols, rows = plot.Size.X // CELL, plot.Size.Z // CELL
	local x = math.round((p.X + plot.Size.X / 2) / CELL - w / 2)
	local z = math.round((p.Z + plot.Size.Z / 2) / CELL - d / 2)
	return math.clamp(x, 0, math.max(cols - w, 0)), math.clamp(z, 0, math.max(rows - d, 0))
end

-- ponytail: 놓인 물건을 전부 훑는다(수백 개까지 충분). 수천 개면 칸 번호 -> 물건 표로 교체
function Grid.canPlace(plot: BasePart, template: Model, x, z, rot): boolean
	local w, d = Grid.footprint(template, rot)
	if x < 0 or z < 0 or (x + w) * CELL > plot.Size.X or (z + d) * CELL > plot.Size.Z then
		return false
	end
	for _, item in (plot :: any).PlacedItems:GetChildren() do
		local ix, iz = item:GetAttribute("X"), item:GetAttribute("Z")
		local iw, id = Grid.footprint(item, item:GetAttribute("Rot"))
		if x < ix + iw and ix < x + w and z < iz + id and iz < z + d then return false end
	end
	return true
end

return Grid
```

### 서버 (Script, `src/server/PlotService.server.luau`)
```lua
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Grid = require(RS:WaitForChild("Shared").PlacementGrid)
local PlayerData = require(script.Parent.PlayerData)

local furniture = RS:WaitForChild("Furniture")
local MAX_ITEMS, MIN_INTERVAL = 200, 0.1

local function remote(name)
	local r = Instance.new("RemoteFunction")
	r.Name, r.Parent = name, RS
	return r
end
local placeRemote, removeRemote = remote("PlaceItem"), remote("RemoveItem")

local freePlots = workspace:WaitForChild("Plots"):GetChildren()
local plotOf, lastCall, entryOf = {}, {}, {} -- [Player], [Player], [Model] = 저장 항목

local function templateOf(id)
	local t = type(id) == "string" and furniture:FindFirstChild(id)
	return t and t:IsA("Model") and t.PrimaryPart and t or nil
end

local function spawnItem(plot, template, entry)
	local item = template:Clone()
	item:SetAttribute("X", entry.x)
	item:SetAttribute("Z", entry.z)
	item:SetAttribute("Rot", entry.r)
	item:PivotTo(Grid.toCFrame(plot, template, entry.x, entry.z, entry.r))
	entryOf[item] = entry
	item.Parent = plot.PlacedItems
end

local function session(player) -- 자기 플롯과 데이터만 돌려준다. 요청 속도도 여기서 제한
	local now = os.clock()
	if now - (lastCall[player] or 0) < MIN_INTERVAL then return end
	lastCall[player] = now
	local data = PlayerData.get(player)
	if data and plotOf[player] then return plotOf[player], data end
end

placeRemote.OnServerInvoke = function(player, id, x, z, rot)
	local plot, data = session(player)
	if not plot then return false, "잠시 후 다시 시도하세요" end
	local template = templateOf(id)
	if not template or not Grid.validRequest(x, z, rot) then return false, "잘못된 요청" end
	if #data.plot >= MAX_ITEMS then return false, "더 놓을 수 없습니다" end
	if not Grid.canPlace(plot, template, x, z, rot) then return false, "여기에는 놓을 수 없습니다" end
	local price = template:GetAttribute("Price") or 0
	if data.coins < price then return false, "코인이 부족합니다" end

	-- 여기부터 yield 금지: 결제와 배치가 함께 끝나야 한다
	PlayerData.set(player, "coins", data.coins - price)
	local entry = { id = id, x = x, z = z, r = rot }
	table.insert(data.plot, entry)
	spawnItem(plot, template, entry)
	return true
end

removeRemote.OnServerInvoke = function(player, item)
	local plot, data = session(player)
	if not plot or typeof(item) ~= "Instance" or item.Parent ~= plot.PlacedItems then return false end
	local index = table.find(data.plot, entryOf[item])
	if not index then return false end
	table.remove(data.plot, index)
	entryOf[item] = nil
	item:Destroy()
	return true -- 환불한다면 여기서 서버가 계산한다. 구매가보다 많이 돌려주지 않는다
end

local function onAdded(player)
	while player.Parent and not PlayerData.get(player) do task.wait(0.2) end
	if not player.Parent then return end
	local plot = table.remove(freePlots)
	if not plot then return warn("[Plot] 남은 플롯 없음:", player.Name) end
	plotOf[player] = plot
	plot:SetAttribute("OwnerUserId", player.UserId) -- 클라이언트는 이 값으로 자기 플롯을 찾는다

	local data = PlayerData.get(player)
	data.plot = data.plot or {}
	for _, entry in data.plot do
		local template = templateOf(entry.id)
		if template and Grid.canPlace(plot, template, entry.x, entry.z, entry.r) then
			spawnItem(plot, template, entry)
		else
			warn("[Plot] 복원 못 한 항목(데이터는 유지):", entry.id)
		end
	end
end

Players.PlayerAdded:Connect(onAdded)
for _, p in Players:GetPlayers() do task.spawn(onAdded, p) end

Players.PlayerRemoving:Connect(function(player)
	local plot = plotOf[player]
	plotOf[player], lastCall[player] = nil, nil
	if not plot then return end
	for _, item in plot.PlacedItems:GetChildren() do
		entryOf[item] = nil
		item:Destroy()
	end
	plot:SetAttribute("OwnerUserId", nil)
	table.insert(freePlots, plot)
end)
```
저장은 PlayerData의 자동 저장, 퇴장, 서버 종료 처리가 맡는다. 놓을 때마다 DataStore를 부르지 않는다.
플롯 이사: 물건을 지우고 빈 플롯으로 `plotOf`를 바꾼 뒤 `data.plot`을 다시 spawn하면 된다. 다른 사람 플롯이면 거부.

## 함정·자주 나는 오류
- **서버가 받은 Position을 그대로 믿기**: 옐롯 배포 모델의 화면 코드와 B Ricey 영상 중간 단계가 이 형태다. 맵 어디에나 놓을 수 있다. 칸 번호만 받고 서버가 CFrame을 만든다.
- 고스트가 카메라 쪽으로 튀어 오름: 레이가 고스트나 캐릭터를 맞힌 것. 고스트의 `CanQuery = false`, 캐릭터 제외. reference.md의 평면 계산은 레이캐스트가 없어 이 문제가 없다.
- 물건이 반 칸 어긋남: 홀수 칸 물건을 중심점 기준으로 스냅한 것. 최소 칸 번호로 스냅하고 중심은 계산한다.
- 회전 후 겹침 판정 오류: 2x1을 90도 돌리면 1x2다. `footprint`를 회전값과 함께 쓴다.
- 물리 겹침(`GetPartBoundsInBox`)으로 판정하면 맞닿은 면이 걸려 크기를 0.1 줄여야 하고, 경계 상자 기준이라 메시 모양은 못 본다. 칸 판정이면 필요 없다. 플롯 안에 나무 같은 장애물이 있으면 그때만 추가한다.
- `DistanceFromCharacter`는 캐릭터가 없으면 0을 돌려줘 거리 검사를 통과한다(B Ricey). 캐릭터 존재를 먼저 확인한다.
- 플롯보다 사람이 많으면 플롯을 못 받는다. Creator Hub의 최대 인원과 맞춘다.
- 저장 후 가구 모델 이름을 바꾸면 복원 안 됨. 위 코드는 데이터를 지우지 않으므로 이름을 되돌리면 복구된다.

## 영상 방식과 현재 방식 차이
| 영상 | 이 스킬 |
|---|---|
| 그리드 값, 높이 보정, 바닥판 크기를 스크립트 여러 줄에서 수동으로 맞춤(옐롯) | `CELL` 하나와 Hitbox 크기에서 계산 |
| 설치 구역 파트에 조금만 걸쳐도 설치됨(옐롯) | 차지하는 칸 전체가 플롯 안이어야 함 |
| 플롯을 RemoteFunction `GetPlot`으로 받음(B Ricey) | `OwnerUserId` Attribute |
| 플롯 템플릿을 ServerStorage에서 복제해 스폰 지점에 놓음(B Ricey) | 맵에 미리 놓음. 플롯 외형이 바뀌는 게임이면 복제 방식 |
| 마우스 `Mouse.Hit` | `GetMouseLocation` + `ViewportPointToRay` |

## 검증 (Studio Play, 위 코드는 Studio 실행 전)
1. reference.md의 자가 점검을 커맨드 바에서 실행: 오류 없음.
2. 배치, R 회전, 겹치면 빨강, 플롯 밖이면 거부. 90도 돌린 플롯에서도 같다.
3. Stop 후 Play: 그대로 복원(API Services 켜야 함).
4. Test 탭에서 서버 + 클라이언트 2명: 서로 다른 플롯, 상대 물건은 못 치움.
5. 클라이언트 커맨드 바에서 `PlaceItem`에 소수, 음수, 없는 이름을 보내 전부 거부되는지.
6. 코인이 정확히 한 번만 줄어드는지, 빠른 연타에서도 확인.

## 출처 (✔ = 화면 확인)
- ✔ Yellot, 블록 설치 시스템: https://youtu.be/vFp8nGss5HE
- B Ricey, Plot Placement #1 플롯과 플레이어: https://youtu.be/FaEMgVDlaNQ
- ✔ B Ricey, Block Placement 가이드: https://youtu.be/NDgnMeJ4CbM
- ✔ MrWonderHow, 가구 배치(그리드, 회전, 저장): https://youtu.be/Wj0NDcryLMA
- 공식(2026-12-22 확인): https://create.roblox.com/docs/reference/engine/classes/WorldRoot , https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits
