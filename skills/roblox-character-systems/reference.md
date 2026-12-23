# 상세 코드: 아이템·충돌·채팅·어드민·밴

서버 코드는 `src/server/`, 별도 표기가 없으면 ServerScriptService의 Script.

## 아이템 지급 (공용)
```lua
-- src/server/Items.luau (ModuleScript). 원본 Tool은 ServerStorage
local ServerStorage = game:GetService("ServerStorage")

local function give(player: Player, name: string, persist: boolean)
	local template = ServerStorage:FindFirstChild(name)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not (template and backpack) then return end
	local function has(container)
		return container ~= nil and container:FindFirstChild(name) ~= nil
	end
	if not (has(backpack) or has(player.Character)) then
		template:Clone().Parent = backpack
	end
	local gear = player:FindFirstChild("StarterGear")
	if persist and gear and not has(gear) then
		template:Clone().Parent = gear
	end
end

return give
```
- 발판 지급: `Touched` → `GetPlayerFromCharacter` → `give(player, "ClassicSword", true)`. `has` 검사가 있어 반복 지급되지 않는다.
- 특정 유저: `local ALLOWED = { [123456] = true }` 후 `ALLOWED[player.UserId]`.
- 게임패스(영상 O76V): `UserOwnsGamePassAsync`는 pcall. 입장 때 지급 + `MarketplaceService.PromptGamePassPurchaseFinished`(서버, purchased가 true)에서도 지급해야 재접속 없이 적용된다(보강). 구매 창은 클라이언트 버튼에서 `PromptGamePassPurchase`.
- 그룹 전용: `pcall(player.IsInGroupAsync, player, GROUP_ID)`.
- 코일류: 영상은 Toolbox 코일 스크립트의 힘 상수를 고쳤다. 직접 만들 때는 `Equipped`/`Unequipped`에서 `JumpPower`·속도 속성을 바꾸고 되돌린다(보강).

## 클릭해서 줍기
파트 구성: Tool > Handle > ClickDetector(또는 ProximityPrompt, 보강). Handle의 `CanTouch = false`로 닿기 획득을 막는다(보강). Script는 Tool 밖 ServerScriptService에 둔다(Tool 안에 두면 복제본까지 따라가 영상처럼 이름 바꿔 지우는 처리가 필요하다).
```lua
local tool = workspace:WaitForChild("Flashlight")
local detector = tool.Handle.ClickDetector
detector.MaxActivationDistance = 12
detector.MouseClick:Connect(function(player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack or tool.Parent ~= workspace then return end
	detector:Destroy()
	tool.Handle.CanTouch = true
	tool.Parent = backpack -- 복제 대신 이동: 한 명만 획득
end)
```

## 들고 있을 때 자세
Tool 안에 `Animation`(이름 `Idle`, AnimationId 입력)과 Script.
```lua
local tool = script.Parent
local track
tool.Equipped:Connect(function()
	local humanoid = tool.Parent:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if animator then
		track = animator:LoadAnimation(tool.Idle)
		track.Priority = Enum.AnimationPriority.Action
		track:Play()
	end
end)
tool.Unequipped:Connect(function()
	if track then track:Stop() end
end)
```

## 랜덤 지급 블록
`ServerStorage.LuckyItems` 폴더에 Tool을 넣고 `local list = folder:GetChildren()`, `list[math.random(#list)]:Clone()`. 같은 Tool을 복제해 넣으면 그만큼 확률이 올라간다. 영상은 먹은 뒤 60초 재사용 대기 + SurfaceGui 카운트다운. 유료라면 항목별 확률을 화면에 표시.

## 플레이어끼리 통과 + 팀 전용 문 (CollisionGroup)
캐릭터 파트는 그룹이 하나뿐이므로 두 기능을 한 스크립트에서 관리한다. 팀 이름 `Red`, `Blue`, 문 파트 이름 `RedDoor` 기준.
```lua
local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")

for _, name in { "P_Red", "P_Blue", "RedDoor" } do
	PhysicsService:RegisterCollisionGroup(name)
end
for _, pair in { {"P_Red","P_Red"}, {"P_Blue","P_Blue"}, {"P_Red","P_Blue"}, {"P_Red","RedDoor"} } do
	PhysicsService:CollisionGroupSetCollidable(pair[1], pair[2], false)
end
workspace.RedDoor.CollisionGroup = "RedDoor"

Players.PlayerAdded:Connect(function(player)
	local function set(part)
		if part:IsA("BasePart") then
			part.CollisionGroup = player.Team and player.Team.Name == "Red" and "P_Red" or "P_Blue"
		end
	end
	local function refresh(character)
		for _, d in character:GetDescendants() do set(d) end
	end
	player.CharacterAdded:Connect(function(character)
		refresh(character)
		character.DescendantAdded:Connect(set)
	end)
	player:GetPropertyChangedSignal("Team"):Connect(function()
		if player.Character then refresh(player.Character) end
	end)
end)
```
팀이 없는 게임은 `Players` 그룹 하나를 자기 자신과 충돌 안 함으로 두면 된다.

## 안전구역
영상(0nGI)은 `Touched`/`TouchEnded`에서 ForceField를 만들고 지우는데, 연결이 계속 쌓이고 판정이 깜빡인다. 대신 서버 루프에서 `workspace:GetPartBoundsInBox(zone.CFrame, zone.Size, params)`로 안에 있는 플레이어를 0.2초마다 갱신한다(보강). `ForceField.Visible = false`로 숨길 수 있다. 무기 스크립트는 `TakeDamage`를 써야 보호된다.

## 출입금지·집 배정
- 킥 파트(영상 A-6w): 사람 판정 없이 `plr:Kick`하면 NPC 접촉에서 오류가 난다. 보통은 킥 대신 `character:PivotTo(spawn.CFrame + Vector3.yAxis * 4)`로 돌려보낸다.
- 1인 1집(영상 OCvl): 빈 부지 목록을 두고 `PlayerAdded`에서 `ServerStorage`의 집 모델(Houses 폴더에서 무작위 가능)을 Clone해 `PivotTo`, 표지판에 이름 표시, `player.RespawnLocation`에 집 SpawnLocation 지정(보강), `PlayerRemoving`에서 삭제·반납. 부지 수는 서버 최대 인원 이상.

## 채팅
- 말풍선: `TextChatService > BubbleChatConfiguration`. `Enabled`, `BackgroundColor3`, `BackgroundTransparency`, `FontFace`, `TextColor3`, `TextSize`, `TailVisible`, `MaxBubbles`(기본 3), `BubbleDuration`(15), `MaxDistance`(100), `MinimizeDistance`(40). 자식 `UICorner`로 모서리 조절. 글자가 잘리면 TextSize를 줄인다.
- 채팅창/입력창: `ChatWindowConfiguration`, `ChatInputBarConfiguration`.
- 플레이어가 입력한 글을 다른 사람에게 표시(공지, 표지판)할 때는 `TextService:FilterStringAsync`를 거친다(보강).

## 어드민
### 외부 어드민 (HD Admin, Kohl's, Adonis)
1. 제작자를 확인하고 공식 배포 모델만 넣는다. 영상(ZlX2) 화면에서 고른 Toolbox 로더는 Settings의 `Admins`/`Owners`/`Creators`에 **모르는 유저 이름이 미리 들어 있었다.** 그대로 쓰면 남에게 관리 권한이 생긴다. 목록을 비우고 본인만 넣는다.
2. HD Admin: 모델 > `Settings`에서 유저 ID, 게임패스, 그룹별 등급 지정. `FreeAdmin`, `Friends`, `VipServerOwner`는 `"NonAdmin"` 유지.
3. Adonis: `Config > Settings`에서 `Admins`, `Prefix`(기본 `:`), `BanMessage`. `DataStoreKey`는 기본값에서 바꾼다.
4. Studio에서 안 먹으면 게시 후 실제 게임에서 확인(영상 관찰, hFb).

### 직접 만들기
영상(NZGn) 구성: 관리자 목록, 명령별 on/off, 접두사, speed/jump/item/공지/tp/part/sound/car. 다운로드 모델은 `FreeAdmin = true`(누구나 관리자)가 기본이었으므로 쓰지 않는다.
```lua
local TextChatService = game:GetService("TextChatService")
local Players = game:GetService("Players")
local ADMINS = { [123456] = true } -- 본인 UserId

local command = Instance.new("TextChatCommand")
command.PrimaryAlias = "/speed"
command.Parent = TextChatService

command.Triggered:Connect(function(source, message)
	if not ADMINS[source.UserId] then return end
	local player = Players:GetPlayerByUserId(source.UserId)
	local value = tonumber(message:match("^%S+%s+(%d+)"))
	if player and value then
		player:SetAttribute("BaseSpeed", math.clamp(value, 0, 200))
	end
end)
```
`/jump`, `/give`, `/tp`도 같은 형태. 대상·아이템 이름은 서버의 허용 목록에서만 찾는다. RemoteEvent로 명령을 받는 구조라면 서버에서 관리자 여부를 다시 검사한다.

## 밴
영상(9p13)은 LocalScript가 `Chatted`에서 금칙어를 찾아 RemoteEvent로 밴을 요청한다. 클라이언트가 안 보내면 그만이고, 영구 밴이 단어 하나로 걸리며, 부분 문자열 오탐도 난다. 기본 채팅 필터가 이미 있으니 꼭 필요할 때만 서버에서 처리하고 기간제로 한다.
```lua
local Players = game:GetService("Players")

local function ban(userId: number, seconds: number, reason: string)
	local ok, err = pcall(function()
		Players:BanAsync({
			UserIds = { userId },
			Duration = seconds, -- -1은 영구
			DisplayReason = reason,
			PrivateReason = reason,
			ExcludeAltAccounts = false,
			ApplyToUniverse = true,
		})
	end)
	if not ok then warn("BanAsync 실패:", err) end
end

local function unban(userId: number)
	local ok, err = pcall(function()
		Players:UnbanAsync({ UserIds = { userId }, ApplyToUniverse = true })
	end)
	if not ok then warn("UnbanAsync 실패:", err) end
end
```
- 금칙어 감지가 필요하면 서버의 `player.Chatted`(TextChatService에서의 동작은 문서 명시 미확인, Play로 확인) 또는 `TextChannel.ShouldDeliverCallback`으로 메시지 차단.
- 영상 방식 DataStore 밴의 해제(Ppq7): Command Bar에서 해당 키를 지우거나, DataStore 이름을 바꿔 전체 초기화. `BanAsync`를 쓰면 `UnbanAsync`면 된다.
- 테스트는 본인 계정이 아닌 테스트 계정으로 한다.
