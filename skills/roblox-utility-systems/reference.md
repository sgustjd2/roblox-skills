# 코드와 설정 상세

직접 작성한 예제이며 Studio에서 실행해 보지 않았다. 붙인 뒤 SKILL.md의 "검증"을 따른다. 공식 문서 확인일은 모두 2026-12-22.

목차: [1 배고픔](#1-배고픔) · [2 실제 시간](#2-실제-시간) · [3 CCTV](#3-cctv) · [4 송금](#4-송금) · [5 플레이타임](#5-플레이타임-리더보드) · [6 그룹 태그](#6-그룹-랭크-태그) · [7 엎드리기](#7-엎드리기) · [8 쉬프트락 키](#8-쉬프트락-키-변경) · [9 음성](#9-음성-채팅) · [10 신규 계정](#10-신규-계정-제한) · [11 화면 방향](#11-화면-방향) · [12 메시지](#12-서버시스템-메시지) · [13 영상](#13-게임-내-영상) · [14 유료 입장](#14-유료-입장) · [15 폰트](#15-폰트) · [16 HD Admin](#16-hd-admin) · [17 ACS](#17-acs-201) · [18 아바타 편집기](#18-아바타-편집기)

## 1. 배고픔
영상 값: 100에서 시작, 1초마다 -1, 0이면 간격마다 체력 -20, 햄버거 +15, 최대 100. 값은 서버가 갖고 HUD는 읽기만 한다.

`src/server/Hunger.server.luau` (Script)
```lua
local Players = game:GetService("Players")
local MAX, TICK, DRAIN, STARVE_DAMAGE = 100, 3, 1, 5

local function onPlayer(player: Player)
	player:SetAttribute("Hunger", MAX)
	player.CharacterAdded:Connect(function()
		player:SetAttribute("Hunger", MAX) -- 부활하면 채움
	end)
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do onPlayer(p) end

while true do
	task.wait(TICK)
	for _, player in Players:GetPlayers() do
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local hunger = player:GetAttribute("Hunger")
		if humanoid and humanoid.Health > 0 and hunger then
			if hunger > 0 then
				player:SetAttribute("Hunger", math.max(0, hunger - DRAIN))
			else
				humanoid:TakeDamage(STARVE_DAMAGE)
			end
		end
	end
end
```
기본 체력 재생 스크립트가 피해를 상쇄할 수 있다. 굶어도 안 죽으면 재생을 조절한다.

음식 Tool 안의 Script(서버). Tool에 `Handle` 파트와 숫자 속성 `Food`를 둔다.
```lua
local Players = game:GetService("Players")
local tool = script.Parent
local eaten = false
tool.Activated:Connect(function()
	local player = Players:GetPlayerFromCharacter(tool.Parent)
	local humanoid = tool.Parent:FindFirstChildOfClass("Humanoid")
	if eaten or not player or not humanoid or humanoid.Health <= 0 then return end
	eaten = true
	local hunger = player:GetAttribute("Hunger") or 0
	player:SetAttribute("Hunger", math.min(100, hunger + (tool:GetAttribute("Food") or 15)))
	tool:Destroy()
end)
```
먹는 동작을 넣으려면 `humanoid.Animator:LoadAnimation(anim):Play()` 후 길이만큼 기다렸다 Destroy(`roblox-animation`).

HUD: `StarterGui.HungerGui.Bar.Fill`, Fill 안 LocalScript
```lua
local player = game:GetService("Players").LocalPlayer
local function render()
	script.Parent.Size = UDim2.fromScale((player:GetAttribute("Hunger") or 100) / 100, 1)
end
player:GetAttributeChangedSignal("Hunger"):Connect(render)
render()
```

## 2. 실제 시간
TextLabel 안 LocalScript. 클라이언트에서 부르면 그 사람의 현지 시간이다.
```lua
while true do
	script.Parent.Text = DateTime.now():FormatLocalTime("A hh:mm:ss", "ko-kr") -- 24시간: "HH:mm:ss"
	task.wait(1)
end
```
| 원하는 시계 | 방법 |
|---|---|
| 세계 표준시(UTC) | `DateTime.now():FormatUniversalTime("HH:mm:ss", "ko-kr")` |
| 한국 시간 고정 | `DateTime.fromUnixTimestamp(os.time() + 9 * 3600):FormatUniversalTime(...)` |
| 게임 시간(+N시간) | 위 식의 9를 바꾼다 |
| 전원 같은 카운트다운 | 서버가 종료 시각을 속성으로 두고 클라이언트는 `workspace:GetServerTimeNow()`로 뺀다 |
| 하늘도 실제 시간 | 서버 1분마다 `Lighting.ClockTime = (os.time() / 3600 + 9) % 24` |

일일 보상은 **서버**에서 날짜 번호로 판정한다. 클라이언트 시계는 기기에서 바꿀 수 있다.
```lua
local today = (os.time() + 9 * 3600) // 86400 -- 한국 자정 기준
if data.lastDaily ~= today then
	data.lastDaily = today -- PlayerData 테이블에 저장
	PlayerData.add(player, "coins", 100)
end
```

## 3. CCTV
영상 구성: 투명 파트의 ProximityPrompt(E) → 폴더 버튼 4개 GUI → 버튼 번호에 맞는 카메라 파트 시점.

- `Workspace.CCTV.Cameras`: Part `1`~`4`. Anchored, CanCollide/CanTouch/CanQuery 끔, Transparency 1. **앞면(Front)** 이 비추는 방향. 속성 `Label`에 장소 이름.
- `Workspace.CCTV.Terminal`: 모니터 앞 투명 파트 + ProximityPrompt(ActionText "CCTV 보기").
- `StarterGui.CCTVGui`: `Enabled = false`, 안에 TextButton `Prev`, `Next`, `Close`, TextLabel `Label`.

CCTVGui 안 LocalScript
```lua
local Players = game:GetService("Players")
local gui = script.Parent
local cctv = workspace:WaitForChild("CCTV")
local prompt = cctv:WaitForChild("Terminal"):WaitForChild("ProximityPrompt")
local player = Players.LocalPlayer
local index = 1

local function show(i)
	local parts = cctv.Cameras:GetChildren()
	if #parts == 0 then return end
	table.sort(parts, function(a, b) return (tonumber(a.Name) or 0) < (tonumber(b.Name) or 0) end)
	index = (i - 1) % #parts + 1
	local part = parts[index]
	gui.Label.Text = part:GetAttribute("Label") or part.Name
	workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
	workspace.CurrentCamera.CFrame = part.CFrame
end

local function close()
	if not gui.Enabled then return end
	gui.Enabled = false
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then workspace.CurrentCamera.CameraSubject = humanoid end
end

local function watch(character)
	character:WaitForChild("Humanoid").Died:Connect(close)
end
if player.Character then task.spawn(watch, player.Character) end
player.CharacterAdded:Connect(watch)

prompt.Triggered:Connect(function()
	gui.Enabled = true
	show(index)
end)
gui.Next.Activated:Connect(function() show(index + 1) end)
gui.Prev.Activated:Connect(function() show(index - 1) end)
gui.Close.Activated:Connect(close)
```
- ScreenGui의 `ResetOnSpawn = false`로 둔다(연결 중복 방지).
- StreamingEnabled면 멀리 있는 장소가 비어 보인다. `CCTV`를 Model로 만들어 `ModelStreamingMode = Persistent`로 두고, 비출 장소는 서버에서 `player:RequestStreamAroundAsync(part.Position)`을 pcall로 먼저 요청한다.
- 벽 모니터에 상시 화면을 띄우는 것은 다른 기능이다. `ViewportFrame`에 모델 복제본을 넣어야 하고 실시간 월드가 아니다.

## 4. 송금
**먼저 구분한다.** 영상의 "송금"은 leaderstats `Money`를 옮기는 게임 내 재화이며 Robux가 아니다.

| | 게임 내 재화 | Robux |
|---|---|---|
| 처리 | 내 서버 코드 | Roblox UI. 제작자는 실행을 통제할 수 없다 |
| API | RemoteEvent + PlayerData | `MarketplaceService:PromptRobuxTransferAsync(sender, receiverUserId, amount)` 서버 전용 |
| 조건 | 내가 정한다 | 보내는 사람이 **Roblox Plus** 구독자, 1회 10~500 Robux |
| 분배 | 100% 이동 | 받는 사람 90%, 게임 10%. Roblox 수수료 없음, 게임 몫 10%는 DevEx 대상, 받은 사람 몫은 대상 아님 |
| 완료 판정 | 서버 잔액 변경 | `BindReceiptHandler` 영수증 |

나이 제한과 보호자 동의가 적용된다. 출처: https://create.roblox.com/docs/production/monetization/robux-transfers · https://create.roblox.com/docs/production/monetization/roblox-plus

두 재화를 한 화면이나 같은 이름·아이콘으로 섞지 않는다. 재화나 아이템을 Robux(또는 Robux로 산 재화)로 살 수 있으면, 유저 간 거래 허용 여부인 `PolicyService:GetPolicyInfoForPlayerAsync(player).IsPaidItemTradingAllowed`를 양쪽 모두 확인하고 실패하면 막는다.

### 게임 내 재화
`ReplicatedStorage.SendCoins`(RemoteEvent). `src/server/SendCoins.server.luau`. `PlayerData`는 `roblox-data-progression`의 모듈.
```lua
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlayerData = require(script.Parent.PlayerData)
local remote = ReplicatedStorage.SendCoins
local MAX_PER_SEND, COOLDOWN, MIN_ACCOUNT_AGE = 10_000, 5, 7
local lastSend = {} -- [Player] = os.clock()

local function validAmount(n)
	return type(n) == "number" and n % 1 == 0 and n >= 1 and n <= MAX_PER_SEND -- NaN, 무한대, 음수, 소수 차단
end
assert(validAmount(1) and not validAmount(-1) and not validAmount(0.5) and not validAmount(0 / 0) and not validAmount(math.huge))

remote.OnServerEvent:Connect(function(sender, targetUserId, amount)
	local now = os.clock()
	if lastSend[sender] and now - lastSend[sender] < COOLDOWN then return end
	lastSend[sender] = now

	if type(targetUserId) ~= "number" or not validAmount(amount) then return end
	local target = Players:GetPlayerByUserId(targetUserId)
	if not target or target == sender then return remote:FireClient(sender, false, "받는 사람을 찾을 수 없습니다") end
	if sender.AccountAge < MIN_ACCOUNT_AGE then return remote:FireClient(sender, false, "신규 계정은 보낼 수 없습니다") end

	-- save는 로드에 실패한 세션이면 false. 저장되지 않는 세션끼리 옮기지 않는다
	if not (PlayerData.save(sender) and PlayerData.save(target)) then
		return remote:FireClient(sender, false, "잠시 후 다시 시도하세요")
	end
	-- 위에서 기다린 동안 바뀌었을 수 있으니 여기서 다시 확인하고, 두 줄 사이에 yield를 넣지 않는다
	local from, to = PlayerData.get(sender), PlayerData.get(target)
	if not from or not to or from.coins < amount then return remote:FireClient(sender, false, "잔액이 부족합니다") end
	PlayerData.add(sender, "coins", -amount)
	PlayerData.add(target, "coins", amount)

	-- ponytail: 두 키 저장은 원자적이지 않다. 사이에 서버가 죽으면 복제/소실 가능. 고가 거래면 거래 기록 키를 둔다
	task.spawn(PlayerData.save, sender)
	task.spawn(PlayerData.save, target)
	remote:FireClient(sender, true, `{target.DisplayName}님에게 {amount} 코인을 보냈습니다`)
	remote:FireClient(target, true, `{sender.DisplayName}님이 {amount} 코인을 보냈습니다`)
end)
Players.PlayerRemoving:Connect(function(p) lastSend[p] = nil end)
```
UI: 이름을 타이핑시키지 말고 접속자 목록에서 고르게 한다(오송금·오타 방지). 받는 사람과 금액을 보여 주는 확인 단계를 둔다.

### Robux
사용자 승인 전에는 구현하지 않는다(유료 서비스). 서버가 금액을 10~500 정수로 검증한 뒤 `PromptRobuxTransferAsync`를 pcall로 호출하고, `RobuxTransferSender`와 `RobuxTransferReceiver` 영수증을 각각 `BindReceiptHandler`로 받는다. 플레이어가 서버에 없으면 `NotProcessedYet`, 처리 후 `Processed`. 프롬프트를 띄운 것은 송금 완료가 아니며, 받는 쪽 승인(보호자 동의 등) 때문에 늦게 확정될 수 있다. 감사 보상은 `TransferRequestId`로 중복 지급을 막는다. 옛 "남의 패스를 사서 기부"는 `roblox-monetization` 참고.

## 5. 플레이타임 리더보드
영상은 두 값을 둔다: 이번 접속 시간과 **한 번에 가장 오래 플레이한 시간**(누적 아님). 순위표에는 OrderedDataStore가 필요하다(보강).

`src/server/PlayTime.server.luau`. leaderstats 폴더는 PlayerData가 만드는 것을 쓴다(없으면 표시만 생략되고 기록은 저장된다).
```lua
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local best = DataStoreService:GetOrderedDataStore("LongestPlayMinutes_v1")
local joinedAt = {}
local pending = 0

local function onPlayer(player)
	local started = os.clock()
	joinedAt[player] = started
	local folder = player:WaitForChild("leaderstats", 30)
	if not folder then return end
	local stat = Instance.new("IntValue")
	stat.Name = "플레이(분)"
	stat.Parent = folder
	while player.Parent do
		stat.Value = (os.clock() - started) // 60
		task.wait(60)
	end
end

local function save(player)
	local started = joinedAt[player]
	if not started then return end
	joinedAt[player] = nil
	local minutes = (os.clock() - started) // 60
	if minutes < 1 then return end
	pending += 1
	local ok, err = pcall(function()
		best:UpdateAsync(tostring(player.UserId), function(old)
			return if minutes > (old or 0) then minutes else nil -- nil이면 쓰지 않음
		end)
	end)
	pending -= 1
	if not ok then warn("[PlayTime] 저장 실패:", err) end
end

Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do task.spawn(onPlayer, p) end
Players.PlayerRemoving:Connect(save)
game:BindToClose(function()
	for _, p in Players:GetPlayers() do task.spawn(save, p) end
	while pending > 0 do task.wait() end
end)

-- 상위 10명. 60초 이상 간격으로만 부른다(서버당 분당 5 + 인원×2회 제한)
local function top10()
	local ok, pages = pcall(function() return best:GetSortedAsync(false, 10) end)
	if not ok then return {} end
	local rows = {}
	for rank, entry in pages:GetCurrentPage() do
		local okName, name = pcall(Players.GetNameFromUserIdAsync, Players, tonumber(entry.key))
		table.insert(rows, { rank = rank, name = if okName then name else "?", minutes = entry.value })
	end
	return rows
end
```
`top10()` 결과를 SurfaceGui TextLabel에 넣는다(서버 Script에서 `Text` 설정 가능). 누적 시간이 필요하면 `return (old or 0) + minutes`. 같은 구조로 방탈출 **클리어 시간**을 만들 때는 더 작은 값을 남기고 `GetSortedAsync(true, 10)`으로 부른다.
한도: https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits

## 6. 그룹 랭크 태그
`ServerStorage.GroupTag`(BillboardGui): Size `{0,200},{0,50}`, StudsOffset `0,2.5,0`, MaxDistance 60, TextLabel `NameLabel`, `RoleLabel`. 그룹 ID는 그룹 페이지 주소의 숫자.

`src/server/GroupTag.server.luau`
```lua
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local template = game:GetService("ServerStorage").GroupTag
local GROUP_ID = 0 -- 내 그룹 ID

local function onCharacter(player, character)
	local head = character:WaitForChild("Head", 10)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not head or not humanoid then return end
	local ok, result = pcall(function()
		return GroupService:GetRolesInGroupAsync(player.UserId, GROUP_ID)
	end)
	local top = ok and result.IsMember and result.Roles[1] -- 높은 역할부터 정렬되어 온다
	local tag = template:Clone()
	tag.NameLabel.Text = player.DisplayName
	tag.RoleLabel.Text = if top then top.Name else ""
	tag.Parent = head
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- 기본 이름표 숨김
end

local function onPlayer(player)
	player.CharacterAdded:Connect(function(c) onCharacter(player, c) end)
	if player.Character then onCharacter(player, player.Character) end
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do task.spawn(onPlayer, p) end
```
- `GetRoleInGroup(Async)`, `GetRankInGroup(Async)`는 deprecated다. 한 사람이 여러 역할을 가질 수 있어 바뀌었다. 공개 역할만 나온다.
- 권한 판정(관리자 문 등)은 역할 이름이나 Rank가 아니라 `Roles[i].Id`로 한다(문서 권장). 결과는 캐시되어 역할 변경이 바로 반영되지 않을 수 있다.
- https://create.roblox.com/docs/reference/engine/classes/GroupService

## 7. 엎드리기
애니메이션: 게임의 리그(R15/R6)로 Rig Builder > Animation Editor. 바닥에 붙은 자세, 모든 관절에 키, Looped, 우선순위 Movement > Publish 후 ID 복사(`roblox-animation`).

`StarterCharacterScripts` LocalScript. 예시 프로젝트의 `default.project.json`에는 StarterCharacterScripts 매핑이 없으니 추가하거나 `src/client`에서 `CharacterAdded`로 연결한다.
```lua
local ContextActionService = game:GetService("ContextActionService")
local character = script.Parent
local humanoid = character:WaitForChild("Humanoid")
local animation = Instance.new("Animation")
animation.AnimationId = "rbxassetid://0" -- 내 애니메이션 ID
local track = humanoid:WaitForChild("Animator"):LoadAnimation(animation)
local PRONE_SPEED, PRONE_HIP = 6, 0.6
local prone, normalSpeed, normalHip = false, 0, 0

local function canStand()
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	return workspace:Raycast(humanoid.RootPart.Position, Vector3.new(0, 4, 0), params) == nil
end

local function updateSpeed()
	if prone then track:AdjustSpeed(if humanoid.MoveDirection.Magnitude > 0 then 1 else 0) end
end

local function toggle(_, state)
	if state ~= Enum.UserInputState.Begin or humanoid.Health <= 0 then return end
	if prone then
		if not canStand() then return end -- 낮은 천장 아래에서는 못 일어남
		prone = false
		track:Stop()
		humanoid.WalkSpeed, humanoid.HipHeight = normalSpeed, normalHip
	else
		prone = true
		normalSpeed, normalHip = humanoid.WalkSpeed, humanoid.HipHeight
		humanoid.WalkSpeed, humanoid.HipHeight = PRONE_SPEED, PRONE_HIP
		track:Play()
		updateSpeed()
	end
end

humanoid:GetPropertyChangedSignal("MoveDirection"):Connect(updateSpeed)
ContextActionService:BindAction("Prone", toggle, true, Enum.KeyCode.C) -- true = 모바일 버튼 자동 생성
ContextActionService:SetTitle("Prone", "엎드리기")
```
- 영상 값은 WalkSpeed 6, HipHeight 0.6(기본 2). 영상은 0.6보다 낮추면 미끄러져 맵 밖으로 나갈 수 있다고 경고한다.
- 0.6과 2는 **R15** 값이다. R6의 HipHeight는 다리 길이에 더하는 상대값이라 그대로 쓰면 안 된다. 복구값은 고정 2/16이 아니라 저장해 둔 원래 값을 쓴다.
- 통로 높이는 실제 캐릭터로 맞춘다. 속도와 높이는 클라이언트 값이라, 통과가 보상과 연결되면 서버에서 위치를 확인한다.

## 8. 쉬프트락 키 변경
우선순위: ① 달리기 키를 다른 키로 바꾼다(가장 안전) ② 필요 없으면 `StarterPlayer.EnableMouseLockOption = false` ③ 꼭 바꿔야 하면 아래.

`src/client/ShiftLockKey.client.luau`
```lua
local scripts = game:GetService("Players").LocalPlayer:WaitForChild("PlayerScripts")
local node = scripts
for _, name in { "PlayerModule", "CameraModule", "MouseLockController", "BoundKeys" } do
	node = node:WaitForChild(name, 10)
	if not node then
		warn("[ShiftLock] 기본 카메라 구조가 바뀜:", name)
		return
	end
end
node.Value = "LeftControl" -- 여러 키는 "LeftControl,F" (Enum.KeyCode 이름)
```
- 영상은 Play 중 `PlayerModule` 전체를 복사해 StarterPlayerScripts에 붙이고 `MouseLockController`를 고친다. 그러면 Roblox의 카메라·조작 업데이트를 더 이상 받지 못한다. 위 방식은 원본을 두고 값만 바꾼다.
- 공식 API가 아니다. 문서는 쉬프트락 관련 API가 폐기되는 중이라며 `UserInputService.MouseBehavior`를 권한다: https://create.roblox.com/docs/reference/engine/classes/StarterPlayer . 2026-12 현재 내부 구조는 미확인이므로 Studio에서 경로를 확인한다.
- LeftControl로 바꾼 뒤 마우스 휠에 쉬프트락이 켜진다는 포럼 제보가 있다(제목만 확인): https://devforum.roblox.com/t/scrolling-on-the-mouse-activates-shiftlock-when-leftcontrol-is-bound/4590218

## 9. 음성 채팅
1. 게시 후 **File > Experience Settings > Communication > Enable Voice Chat** > 저장 > 다시 게시. 새 게임은 기본으로 켜져 있다(100명 이하).
2. 장소 최대 인원이 **100명 이하**여야 한다: Creator Dashboard > Configurations > Places > Access > Maximum Visitor Count. 줄인 뒤 옛 서버는 재시작한다.
3. 이용자는 13세 이상 연령 확인(나라에 따라 신분증 확인)을 마치고 본인 설정에서 켜야 한다. 게임이 대신 켤 수 없다.
4. 기본은 가까울수록 크게 들리는 근접 음성이다. 팀 전용, 무전기 등은 `VoiceChatService.UseAudioApi = Enabled` 후 `AudioDeviceInput`을 제어한다.
5. 확인: `VoiceChatService:IsVoiceEnabledForUserIdAsync(userId)`(pcall). 음성을 못 쓰는 사람도 채팅·핑으로 같은 정보를 전할 수 있게 한다.

영상(2022)의 "30명 이하", Game Settings > Options > Spatial Voice는 옛 조건·메뉴다. https://create.roblox.com/docs/chat/voice-chat

## 10. 신규 계정 제한
`Player.AccountAge`는 가입 후 지난 **일수**다. 서버 Script:
```lua
local Players = game:GetService("Players")
local MIN_DAYS = 7
local function check(player)
	if player.AccountAge < MIN_DAYS then
		player:Kick(`가입 후 {MIN_DAYS}일이 지난 계정만 들어올 수 있습니다.`)
	end
end
Players.PlayerAdded:Connect(check)
for _, p in Players:GetPlayers() do check(p) end
```
처음 로블록스를 시작한 정상 이용자도 쫓겨나고, 오래된 계정의 악용은 막지 못한다. 기본은 킥 대신 **송금, 거래, 순위 등록처럼 악용되는 기능만** 나이로 제한하고, 킥은 공격을 받는 동안에만 켠다. 악성 이용자는 `Players:BanAsync`(`roblox-character-systems`).

## 11. 화면 방향
`StarterGui.ScreenOrientation`(기본 `Sensor` = 기기 방향을 따라 세로도 됨)

| 값 | 동작 |
|---|---|
| **LandscapeSensor** | 가로 고정, 좌우 뒤집기는 허용. 가로 게임 기본 추천 |
| LandscapeLeft / Right | 한쪽 가로로 고정(영상 방식) |
| Portrait | 세로 고정 |

접속 중인 사람에게는 적용되지 않는다. 그때는 LocalScript에서 `PlayerGui.ScreenOrientation`을 바꾼다. Rojo로 고정하려면 `default.project.json`의 DataModel 아래에 `"StarterGui": { "$className": "StarterGui", "$properties": { "ScreenOrientation": "LandscapeSensor" } }`. https://create.roblox.com/docs/reference/engine/classes/StarterGui

## 12. 서버/시스템 메시지
파트를 밟으면 전원에게 알리기. `ReplicatedStorage.Announce`(RemoteEvent), 파트 안 Script:
```lua
local Players = game:GetService("Players")
local remote = game:GetService("ReplicatedStorage").Announce
local done = {} -- 접속당 한 번
script.Parent.Touched:Connect(function(hit)
	local player = Players:GetPlayerFromCharacter(hit:FindFirstAncestorOfClass("Model"))
	if not player or done[player] then return end
	done[player] = true
	remote:FireAllClients("summit", player.DisplayName) -- 문장이 아니라 종류와 이름만 보낸다
end)
Players.PlayerRemoving:Connect(function(p) done[p] = nil end)
```
`src/client/Announce.client.luau`. `StarterGui.AnnounceGui.Label`은 ResetOnSpawn 끔, 화면 위 바깥 `{0.5,0},{-0.2,0}`, AnchorPoint `0.5,0`.
```lua
local TweenService = game:GetService("TweenService")
local TextChatService = game:GetService("TextChatService")
local remote = game:GetService("ReplicatedStorage"):WaitForChild("Announce")
local gui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("AnnounceGui")
local label = gui:WaitForChild("Label")
local TEXT = { summit = "%s 님이 정상에 도착했습니다!" }
local queue, running = {}, false

local function slide(y)
	local t = TweenService:Create(label, TweenInfo.new(0.2), { Position = UDim2.fromScale(0.5, y) })
	t:Play()
	t.Completed:Wait()
end

remote.OnClientEvent:Connect(function(kind, name)
	if not TEXT[kind] then return end
	local message = TEXT[kind]:format(name)
	local channels = TextChatService:FindFirstChild("TextChannels")
	local channel = channels and channels:FindFirstChild("RBXGeneral")
	if channel then channel:DisplaySystemMessage(`[시스템] {message}`) end

	table.insert(queue, message)
	if running then return end
	running = true
	while #queue > 0 do
		label.Text = table.remove(queue, 1)
		slide(0.05)
		task.wait(3)
		slide(-0.2)
	end
	running = false
end)
```
- `DisplaySystemMessage`는 클라이언트 전용이고 그 사람에게만 보이며, **자동으로 필터링되지 않는다**. 이용자가 쓴 글을 넣으려면 서버에서 `TextService:FilterStringAsync`를 거친다. https://create.roblox.com/docs/reference/engine/classes/TextChannel
- 색: RichText `<font color="#5AA0FF">...</font>`.
- 반복 안내는 LocalScript에서 `while true do ... task.wait(120) end`. 영상의 5초 간격은 채팅을 덮으니 1~3분 이상으로 둔다. 구독·좋아요 요구 문구는 넣지 않는다.

## 13. 게임 내 영상
업로드 조건: 13세 이상 신분증 인증, `.mp4`/`.mov`, 5분 이하, 4096×2160 이하, 3.75GB 미만, 하루 20개, **1개당 2,000 Robux**(실패·재업로드 비용을 고려해 사용자 승인 후). Studio에서 File > Beta Features > **Video Uploads**를 켠다. Asset Manager, Creator Dashboard에서 올린다. 권리가 있는 영상만 쓴다. https://create.roblox.com/docs/ui/video-frames

1. 화면 파트를 16:9로 만들고 Anchored.
2. 파트 > `SurfaceGui`(Face를 보이는 면으로) > `VideoFrame`, Size `{1,0},{1,0}`.
3. `Video = rbxassetid://ID`, `Looped`, `Playing` 켬.

동시에 재생되는 영상은 **최대 2개**다. 가까이 갔을 때만 켜고 벗어나면 `Pause()`한다. 소리는 `Volume`으로 줄이고 끄기 버튼을 둔다. 소리를 특정 스피커에서 내야 하면 `VideoPlayer` + `VideoDisplay` + `Wire`: https://create.roblox.com/docs/reference/engine/classes/VideoPlayer
단순 반복 화면(타이틀, 간판)은 `roblox-gui-ui`의 이미지로 충분한지 먼저 본다.

## 14. 유료 입장
설정·가격 변경은 사용자가 직접 한다.

| | Robux | 현지 통화 |
|---|---|---|
| 가격 | 25~1000 Robux | $9.99 / $29.99 / $49.99 |
| 제작자 몫 | 저장 전 화면에 표시되는 예상 수익 확인(비율은 이 문서에서 미확인) | 50% / 60% / 70%에서 세금 등 차감 |
| 자격 | 이메일 인증, 계정 30일 이상 | 이메일, 13세 이상 신분증, Tipalti 계정 |
| 환불 | 없음 | 48시간 |
| 지급 보류 | 최대 7일 | 최소 60일 |

- 경로: Creator Hub > Creations > 게임 > **Audience > Access Settings > Payment**.
- Robux 유료 게임은 공개 상태여야 하고 비공개 서버를 쓸 수 없으며 Xbox에서 이용할 수 없다.
- 베타를 유료로 열면 베타임을 구매 전에 알린다. 제작자 본인에게는 가격이 안 보이니 다른 계정으로 확인한다(영상).
- **Demo mode**를 켜면 미구매자도 들어온다. 서버에서 `MarketplaceService:PlayerOwnsAssetAsync(player, game.PlaceId)`를 pcall로 확인해 구역을 나누고, 실패하면 데모로 처리한다.
- https://create.roblox.com/docs/production/monetization/paid-access-robux · https://create.roblox.com/docs/production/monetization/paid-access-local-currency

## 15. 폰트
- 추가: Toolbox > Fonts 탭 > 폰트 클릭 → TextLabel의 `FontFace`에서 선택. 돋보기로 미리보기, 상세에서 제작자·버전 확인.
- 코드: `label.FontFace = Font.fromId(8836875837, Enum.FontWeight.Bold)` 또는 기본 폰트 `Font.fromName("Montserrat")`. https://create.roblox.com/docs/reference/engine/datatypes/Font
- 영상(2023) 시점에 Toolbox 폰트는 한글을 지원하지 않았고 현재 지원 여부는 **미확인**. 한글이 대체 글꼴로 나오면 한 문장 안에서 굵기와 높이가 달라 보인다. 실제 문장(받침, 숫자, 괄호 포함)을 넣어 확인하고, 제목 장식이 필요하면 글자를 이미지로 만든다.
- 대문자만 있는 폰트가 있다(소문자를 넣어 확인).

## 16. HD Admin
설치·점검 원칙은 `roblox-character-systems/reference.md`의 "외부 어드민". 이 영상에서 추가로 확인한 `Settings` 항목:

| 항목 | 용도와 권장값 |
|---|---|
| `Ranks` | 5 Owner, 4 HeadAdmin, 3 Admin, 2 Mod(한 번에 한 명), 1 VIP(자기 자신만), 0 NonAdmin. `{"이름", UserId}` 형식이며 이름은 바뀔 수 있으니 UserId로 넣는다. Owner는 제작자에게 자동 |
| `Gamepasses`, `Assets` | `[ID] = "VIP"`. Mod 이상은 팔지 않는다(다른 사람을 제재할 수 있음) |
| `Groups` | 그룹 ID와 역할 등급별 권한. 역할 등급은 그룹 구성 > 역할에서 확인. 가입자 전체에게 Mod를 주지 않는다 |
| `Friends`, `VipServerOwner`, `FreeAdmin` | `NonAdmin` 유지 |
| 밴 목록 | 이름 입력 방식. 새로 만들 때는 `BanAsync` 권장 |
| `Prefix`, `WelcomeBadgeId`, `ChatColors` | 명령 접두사, 방문 배지 ID, 등급별 채팅 색 |
| 명령별 등급 | 예: kick을 Owner만. 위험한 명령(ban, shutdown 류)은 상위 등급으로 |

테스트로 자기 이름을 밴 목록에 넣으면 자신이 쫓겨난다. 빼고 다시 시작한다.

## 17. ACS 2.0.1
외부 총기 엔진. 설정 항목은 `roblox-combat-npc`에 있다. 받기 전에 배포자와 스크립트를 점검한다. 여기서는 설치 순서만:
1. 모델 안 폴더 이름이 곧 설치 위치다. `Ungroup in SoundService`, `StarterPlayerScripts`, `ServerScriptService`, `ReplicatedStorage`(ACS_Engine), `StarterCharacterScripts`, `Workspace`로 옮겨 각각 Ungroup(Ctrl+U).
2. 총 Tool 묶음은 `StarterPack`(시험용)이나 `ServerStorage`(지급용).
3. 빈 모델 껍데기를 지운다.
4. 게시 후 Avatar 설정에서 **R6**, 애니메이션 Standard. 2.0.1은 R6 전용이라고 영상이 설명한다. R15 애니메이션과 같이 쓸 수 없다.

기존 코드가 ServerScriptService/StarterCharacterScripts에 있는 게임에는 새 place에서 먼저 시험한다. 폭력 묘사는 연령 등급 설문에 반영한다(`roblox-publishing`).

## 18. 아바타 편집기
영상은 Roblox의 데모 장소를 열어 `AvatarEditorInGameSetup` 폴더를 자기 게임의 `ServerScriptService`로 복사한다. 버튼 모양은 폴더 안 `ShowAndLeave` ScreenGui를 잠시 StarterGui로 옮겨 고친 뒤 되돌린다. 현재 문서의 예제 장소는 "Simple Avatar Editor Demo": https://create.roblox.com/docs/players/avatar-editor

직접 만들 때 필요한 호출(LocalScript, LocalPlayer 대상):
```lua
local AvatarEditorService = game:GetService("AvatarEditorService")
local MarketplaceService = game:GetService("MarketplaceService")
local player = game:GetService("Players").LocalPlayer

-- 버튼을 눌렀을 때만 요청한다. 허락은 접속마다 새로 받는다
local function requestInventory(): boolean
	AvatarEditorService:PromptAllowInventoryReadAccess()
	return AvatarEditorService.PromptAllowInventoryReadAccessCompleted:Wait() == Enum.AvatarPromptResult.Success
end

local function saveCurrentLook(): boolean -- 계정의 실제 아바타가 바뀐다
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return false end
	AvatarEditorService:PromptSaveAvatar(humanoid:GetAppliedDescription(), humanoid.RigType)
	return AvatarEditorService.PromptSaveAvatarCompleted:Wait() == Enum.AvatarPromptResult.Success
end

local function buy(assetId: number)
	MarketplaceService:PromptPurchase(player, assetId)
end
```
- 옷장: `GetInventoryAsync({ Enum.AvatarAssetType.Hat })`(허락 필요), 검색: `SearchCatalogAsync(CatalogSearchParams)`. `Async` 없는 옛 이름은 deprecated. 요청은 게임 단위로 제한되므로 pcall과 결과 캐시를 쓴다.
- 수익: 게임 안에서 아바타 아이템이 팔리면 게임 주인 40%, 제작자 30%. 판매 후 30일 보류. https://create.roblox.com/docs/marketplace/marketplace-fees-and-commissions
- "입어보기"는 게임 안 외형만, "저장"은 계정 전체에 반영된다. 버튼 문구로 구분한다.
