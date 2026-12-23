# 추가 패턴

모두 `SKILL.md`의 `PlayerData`를 쓰는 서버 코드. 위치: `src/server/`.

## 배지 (Server Script)
배지 생성: Creator Hub > Creations > 게임 ⋯ > Create Badge. 게임당 24시간(GMT) 5개 무료, 이후 개당 100 Robux (2026-12-22 확인). 배지 페이지 URL의 숫자가 BadgeId.

```lua
local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")

local BADGE_JOIN, BADGE_PART, BADGE_LV100 = 0, 0, 0 -- 실제 ID
local ITEM = game:GetService("ServerStorage"):WaitForChild("ClassicSword")

local function has(player, id)
	local ok, result = pcall(BadgeService.UserHasBadgeAsync, BadgeService, player.UserId, id)
	return ok and result
end

local function giveItem(player)
	ITEM:Clone().Parent = player:WaitForChild("StarterGear") -- 리스폰 후에도 유지
	ITEM:Clone().Parent = player:WaitForChild("Backpack")
end

local function award(player, id)
	if has(player, id) then return false end
	local ok, awarded = pcall(BadgeService.AwardBadgeAsync, BadgeService, player.UserId, id)
	return ok and awarded
end

Players.PlayerAdded:Connect(function(player)
	award(player, BADGE_JOIN) -- 접속 배지
	if has(player, BADGE_PART) then giveItem(player) end -- 배지 보유자 아이템
	local level = player:WaitForChild("leaderstats"):WaitForChild("Level")
	local function check()
		if level.Value >= 100 then award(player, BADGE_LV100) end
	end
	level.Changed:Connect(check)
	check()
end)

local busy = {}
workspace:WaitForChild("BadgePart").Touched:Connect(function(hit) -- 밟으면 배지
	local player = Players:GetPlayerFromCharacter(hit.Parent)
	if not player or busy[player] then return end
	busy[player] = true
	if award(player, BADGE_PART) then giveItem(player) end -- 받는 즉시 지급
	task.wait(1)
	busy[player] = nil
end)
```
영상의 "배지 보유자만 통과 문"은 LocalScript에서 `UserHasBadgeAsync` 후 `door.CanCollide = false`. 연출용으로만 쓰고, 보상 구역은 SKILL.md의 서버 텔레포트 문처럼 서버에서 `has()`로 판정한다.
영상의 "제작자 접속 시 모두에게 배지"는 이벤트용. 제작자 판정은 닉네임이 아니라 UserId로 한다 (보강).

## 코드 시스템
영상 구조: ReplicatedStorage RemoteEvent `CodeEvent`, ServerScriptService 처리 Script, StarterGui 입력창. 코드 목록은 `{code, value, reward}` 테이블.
영상 화면 코드의 문제: 중복 기록 키가 `UserId..보상종류`라서 같은 보상(Coin)을 주는 새 코드를 못 받는다. 서버 Script에서 `script.Parent.Text`로 결과를 표시한다. 아래는 고친 버전 (RemoteFunction으로 결과 반환).

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlayerData = require(script.Parent.PlayerData)

local CODES = { -- 서버에만 둔다
	UPDATE = { coins = 100 },
	OPEN2026 = { coins = 50 },
}

local redeem = Instance.new("RemoteFunction")
redeem.Name, redeem.Parent = "RedeemCode", ReplicatedStorage

local last = {}
redeem.OnServerInvoke = function(player, text)
	if type(text) ~= "string" or #text > 30 then return "잘못된 코드" end
	if os.clock() - (last[player] or 0) < 1 then return "잠시 후 다시" end
	last[player] = os.clock()

	local code = string.upper(text)
	local reward, data = CODES[code], PlayerData.get(player)
	if not reward then return "없는 코드" end
	if not data then return "데이터 로딩 중" end
	if data.codes[code] then return "이미 사용함" end
	data.codes[code] = true
	PlayerData.add(player, "coins", reward.coins)
	PlayerData.save(player)
	return "지급 완료"
end
game:GetService("Players").PlayerRemoving:Connect(function(p) last[p] = nil end)
```
클라이언트(버튼의 LocalScript): `resultLabel.Text = ReplicatedStorage:WaitForChild("RedeemCode"):InvokeServer(textBox.Text)`.
아이템 보상은 `{ tool = "ClassicSword" }`를 두고 ServerStorage에서 복제한다. 영구 아이템이면 데이터에 보유 목록을 저장해 접속 때 다시 지급 (보강). 영상은 아이템 원본을 ReplicatedStorage에 두는데, 클라이언트에 노출되므로 ServerStorage에 둔다.

## 킬 퀘스트
영상 구성: 퀘스트 발판(`Quest1`, `Quest2`) → RemoteEvent `Quest:FireClient` → 수락(Yes/No) GUI → 무기 스크립트가 처치 시 FireClient → "n/목표" 표시 → 보상. 몬스터 모델 이름이 몬스터 레벨. 메뉴에서 퀘스트 위치 안내 GUI.
영상은 목표·보상 값을 Yes 버튼의 **LocalScript**에 둔다(화면: Level=5, monsterkill=3, point=1, coin=100). 보상 조작이 가능하므로 값과 진행도는 서버에만 둔다.

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlayerData = require(script.Parent.PlayerData)

local QUESTS = {
	Quest1 = { mob = "1", need = 3, coins = 100 },
	Quest2 = { mob = "100", need = 5, coins = 10000 },
}

local function remote(name)
	local r = Instance.new("RemoteEvent")
	r.Name, r.Parent = name, ReplicatedStorage
	return r
end
local accept, progress = remote("QuestAccept"), remote("QuestProgress")

local active = {} -- [player] = { id, count } : 접속 중에만 유지

accept.OnServerEvent:Connect(function(player, id)
	if type(id) ~= "string" or not QUESTS[id] or active[player] then return end
	active[player] = { id = id, count = 0 }
	progress:FireClient(player, id, 0, QUESTS[id].need)
end)

local Quest = {}
function Quest.onKill(player, mobName) -- 무기/데미지 서버 코드에서 처치가 확정될 때 1회 호출
	local q = active[player]
	local def = q and QUESTS[q.id]
	if not def or def.mob ~= mobName then return end
	q.count += 1
	progress:FireClient(player, q.id, q.count, def.need)
	if q.count >= def.need then
		active[player] = nil
		PlayerData.add(player, "coins", def.coins)
	end
end
game:GetService("Players").PlayerRemoving:Connect(function(p) active[p] = nil end)
return Quest
```
ModuleScript(`src/server/Quest.luau`)로 두고, 시작 시 한 번 `require`한다. RemoteEvent 생성이 끝나기 전 클라이언트는 `WaitForChild`.

처치 1회 판정(무기 쪽): 영상 코드는 `Activated`마다 `Handle.Touched`를 새로 연결해 연결이 누적되고, PvP 분기에서 `find:TakeDamage`(nil)를 호출한다. `Touched`는 장착 시 한 번만 연결하고, 죽은 몬스터에는 Attribute(`Dead`)를 찍어 보상 중복을 막는다. 전투 상세는 `roblox-combat-npc`.

## 팀 저장
영상은 `TeamColor.Name`을 저장하고 `wait(2)` 후 적용, `LoadCharacter`. PlayerData의 `team` 필드로 합치면:
```lua
local Players = game:GetService("Players")
local Teams = game:GetService("Teams")
local PlayerData = require(script.Parent.PlayerData)

Players.PlayerAdded:Connect(function(player)
	player:GetPropertyChangedSignal("Team"):Connect(function()
		if player.Team then PlayerData.set(player, "team", player.Team.Name) end
	end)
	player:WaitForChild("leaderstats", 30) -- 로드 완료 신호
	local data = PlayerData.get(player)
	local team = data and Teams:FindFirstChild(data.team)
	if team then
		player.Team = team
		player:LoadCharacterAsync()
	end
end)
```
`player.Team` 변경 연결이 자동 팀 배정 값을 먼저 기록할 수 있으므로, 각 Team의 `AutoAssignable`을 끄고 기본 팀 하나만 켠다 (보강).

## 점수 발판 3종과 초당 증가
- 무제한: `Touched`마다 지급(연타 지급되므로 비권장).
- 쿨타임: 플레이어별 `busy[player]`. 영상은 발판 공용 변수라 한 명이 밟으면 모두 대기한다.
- 1회: `claimed[player.UserId] = true`. 접속을 넘어 1회면 PlayerData에 기록 (보강).
```lua
local claimed = {}
script.Parent.Touched:Connect(function(hit)
	local player = game:GetService("Players"):GetPlayerFromCharacter(hit.Parent)
	if not player or claimed[player] then return end
	claimed[player] = true
	require(game:GetService("ServerScriptService").Server.PlayerData).add(player, "coins", 1)
	task.wait(5) -- 1회용이면 이 두 줄 삭제
	claimed[player] = nil
end)
```
- 초당 점프력/속도: 값은 데이터에, 적용은 `CharacterAdded`마다. 영상 코드는 첫 캐릭터만 잡아 리스폰 후 적용이 끊긴다. `Humanoid.UseJumpPower = true` 후 `JumpPower`, 속도는 `WalkSpeed`. 상한을 둔다 (보강).
- 스피드런 다음 레벨 문: 터치 → 팀 변경, `WalkSpeed` 복원, `Level2` 파트 위로 `PivotTo`. 팀 색을 레벨마다 다르게, 시작 체크포인트는 `CanCollide=false` 투명 파트.

## 게임 파일 백업
File > Save to File(로컬 .rbxl), 열 때는 File > Open from File. Publish to Roblox는 온라인 저장. Rojo 프로젝트의 코드는 git이 원본이고 Studio에서 만든 지형·모델만 place에 남는다 (보강).
