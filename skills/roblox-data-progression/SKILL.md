---
name: roblox-data-progression
description: "로블록스 저장·성장 시스템: DataStore 데이터 저장, leaderstats 리더보드, 배지, 코드 입력, 레벨·경험치, 퀘스트, 환생, 팀 저장, 레벨/배지 문. keywords: DataStoreService, UpdateAsync, BadgeService, redeem code, quest, rebirth"
---
# 데이터 저장과 성장 시스템

## 언제 쓰나
- 재화·레벨을 나갔다 와도 유지, 리더보드 표시, 배지, 코드 보상, 퀘스트, 환생, 조건부 문.
- 관련 스킬: `roblox-monetization`(결제 저장은 여기의 PlayerData를 씀), `roblox-luau-scripting`, `roblox-gui-ui`, `roblox-combat-npc`.
- 추가 패턴(배지, 배지 아이템·문, 코드, 퀘스트, 팀 저장, 발판): [reference.md](reference.md)

## 작업 순서 (Studio)
1. 게임을 한 번 게시: File > Publish to Roblox. 게시 전에는 DataStore·배지가 동작하지 않는다.
2. Game Settings > Security > **Enable Studio Access to API Services** ON > Save. Studio 테스트도 실제 저장소에 쓰므로, 운영 중 게임은 별도 테스트 게임(복제 place)에서 시험한다 (보강).
3. 저장 코드는 서버에만 둔다. Rojo: `src/server/PlayerData.luau`(ModuleScript), 사용하는 Script는 `src/server/*.server.luau`. Rojo 없이면 ServerScriptService에 같은 구성.
4. 저장할 값은 테이블 하나(Key = `p_<UserId>`)에 모은다. 값마다 저장소를 만들지 않는다 (보강).
5. leaderstats는 Player 아래 **Folder** 이름 `leaderstats`(정확히 소문자), 자식 IntValue의 Name이 열 제목.

## 코드 패턴

### PlayerData (ModuleScript, ServerScriptService / `src/server/PlayerData.luau`)
```lua
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local store = DataStoreService:GetDataStore("PlayerData_v1")
local DEFAULT = { coins = 0, level = 1, exp = 0, rebirths = 0, codes = {}, receipts = {}, team = "" }
local STATS = { coins = "Coins", level = "Level", rebirths = "Rebirths" }

local PlayerData = {}
local sessions = {} -- [Player] = { data, loaded }

local function retry(fn)
	for attempt = 1, 3 do
		local ok, result = pcall(fn)
		if ok then return true, result end
		warn("[PlayerData]", result)
		if attempt < 3 then task.wait(2 ^ attempt) end
	end
	return false, nil
end

local function key(player) return "p_" .. player.UserId end

function PlayerData.get(player)
	local s = sessions[player]
	return s and s.data
end

-- 구매 지급 전에 확인한다. 로드에 실패한 데이터는 저장되지 않는다.
function PlayerData.isLoaded(player): boolean
	local s = sessions[player]
	return s ~= nil and s.loaded
end

-- 로드에 실패한 세션은 절대 저장하지 않는다(기존 데이터 덮어쓰기 방지). 성공 여부를 돌려준다.
function PlayerData.save(player): boolean
	local s = sessions[player]
	if not s or not s.loaded then return false end
	-- ponytail: 세션 잠금 없음. 빠른 서버 이동/거래가 있는 게임은 UpdateAsync 메타데이터 잠금이나 ProfileStore로 교체
	return (retry(function()
		store:UpdateAsync(key(player), function()
			return s.data, { player.UserId }
		end)
	end))
end

-- 값 변경은 이 함수로만 해서 leaderstats와 항상 일치시킨다
function PlayerData.set(player, field, value)
	local data = PlayerData.get(player)
	if not data then return end
	data[field] = value
	local folder = player:FindFirstChild("leaderstats")
	if folder and STATS[field] then folder[STATS[field]].Value = value end
end

function PlayerData.add(player, field, amount)
	local data = PlayerData.get(player)
	if data then PlayerData.set(player, field, data[field] + amount) end
end

local function onAdded(player)
	local ok, saved = retry(function() return store:GetAsync(key(player)) end)
	if not player.Parent then return end
	local data = {}
	for k, v in DEFAULT do data[k] = if type(v) == "table" then table.clone(v) else v end -- 표를 플레이어끼리 공유하지 않게(중첩 표는 깊은 복사 필요)
	for k, v in saved or {} do data[k] = v end
	sessions[player] = { data = data, loaded = ok }
	if not ok then warn("[PlayerData] 로드 실패, 이번 접속은 저장 안 함:", player.Name) end -- UI로도 알릴 것

	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	for field, title in STATS do
		local v = Instance.new("IntValue")
		v.Name, v.Value, v.Parent = title, data[field], folder
	end
	folder.Parent = player
end

Players.PlayerAdded:Connect(onAdded)
for _, p in Players:GetPlayers() do task.spawn(onAdded, p) end

Players.PlayerRemoving:Connect(function(player)
	PlayerData.save(player)
	sessions[player] = nil
end)

game:BindToClose(function() -- 서버 종료 시 전원 저장이 끝날 때까지 대기
	local pending = 0
	for player in sessions do
		pending += 1
		task.spawn(function()
			PlayerData.save(player)
			pending -= 1
		end)
	end
	while pending > 0 do task.wait() end
end)

task.spawn(function() -- 자동 저장
	while true do
		task.wait(120)
		for player in sessions do task.spawn(PlayerData.save, player) end
	end
end)

return PlayerData
```

### 레벨·환생 (ModuleScript `src/server/Progression.luau`, 환생은 영상에 없음 (보강))
```lua
local PlayerData = require(script.Parent.PlayerData)
local Progression = {}
local function need(level) return 100 * level end

function Progression.addExp(player, amount) -- 서버에서만 호출
	local d = PlayerData.get(player)
	if not d then return end
	local exp, level = d.exp + amount, d.level
	while exp >= need(level) do
		exp -= need(level)
		level += 1
	end
	PlayerData.set(player, "exp", exp)
	PlayerData.set(player, "level", level)
end

function Progression.rebirth(player) -- RemoteEvent에서 호출해도 조건은 여기서 검사
	local d = PlayerData.get(player)
	if not d or d.level < 50 * (d.rebirths + 1) then return false end
	PlayerData.set(player, "rebirths", d.rebirths + 1)
	PlayerData.set(player, "level", 1)
	PlayerData.set(player, "exp", 0)
	PlayerData.set(player, "coins", 0)
	return true -- 획득량 배수는 (1 + rebirths)로 계산
end

return Progression
```

### 레벨 제한 문
영상 방식(StarterPlayerScripts의 LocalScript에서 `CanCollide=false`)은 본인 화면만 여는 연출로는 되지만, 클라이언트 값은 조작 가능하다. 보상 구역은 서버가 판정해 이동시킨다. Server Script:
```lua
local Players = game:GetService("Players")
local PlayerData = require(script.Parent.PlayerData)
local door = workspace:WaitForChild("LevelDoor") -- Anchored 파트
local target = workspace:WaitForChild("Level2")   -- 도착 지점 파트

door.Touched:Connect(function(hit)
	local player = Players:GetPlayerFromCharacter(hit.Parent)
	local data = player and PlayerData.get(player)
	if data and data.level >= 5 then
		player.Character:PivotTo(target.CFrame * CFrame.new(0, 3, 0))
	end
end)
```

## 함정·자주 나는 오류
- **LocalScript에서 leaderstats 값 올리기**(클리커 영상 화면): 서버에 복제되지 않아 저장·다른 플레이어에게 반영 안 됨. 클릭은 `tool.Activated`를 서버 Script에서 받거나 RemoteEvent(수량 인자 없이 "클릭했다"만, 서버 쿨타임)로.
- `leaderstats`를 IntValue로 만드는 영상 코드 → Folder 사용.
- 로드 실패 후 기본값 저장 = 데이터 초기화. `GetAsync`를 pcall 없이 호출하면 실패 시 스크립트가 죽는다.
- PlayerRemoving만 있고 BindToClose가 없으면 서버 종료(특히 Studio Stop) 때 저장 누락.
- 키·저장소 이름 50자, 값 약 4MB 제한. 요청 예산 초과를 피하려고 값이 바뀔 때마다 저장하지 않는다.
- UpdateAsync 콜백 안에서 yield 금지.
- 저장 테이블에는 문자열·숫자·불리언·테이블만. Instance, Vector3, BrickColor는 이름/숫자로 바꿔 저장. 테이블 키는 문자열로 통일.
- `Touched`는 초당 여러 번 발생한다. 보상은 플레이어별 디바운스.
- 툴박스 모델(퀘스트·상점 킷)은 `require(숫자)`, `getfenv`, `loadstring`, `HttpService`, 숨은 Script를 검색해 백도어 점검.

## 영상 방식과 현재 방식 차이
| 영상 | 현재 |
|---|---|
| `wait()`, `while wait(1) do` | `task.wait()`, `while true do task.wait(1)` |
| `GetAsync`/`SetAsync` 직접, 재시도 없음 | pcall + 재시도 + `UpdateAsync` + `BindToClose` |
| `AwardBadge`, `UserHasBadge` | `AwardBadgeAsync`, `UserHasBadgeAsync` (구 이름은 deprecated) |
| `Humanoid:LoadAnimation` | `Humanoid.Animator:LoadAnimation` |
| `plr.userId`, `playerFromCharacter` | `plr.UserId`, `GetPlayerFromCharacter` |
| `hit.Parent.CFrame` 직접 대입 | `Character:PivotTo()` |
| `LoadCharacter()` | `LoadCharacterAsync()` |
| 모델 > Service 버튼으로 Teams 추가 | Explorer에서 `Teams` 서비스 +(Insert Service), 그 아래 Team 추가 |
| 웹사이트 만들기 탭에서 배지 생성 | Creator Hub(create.roblox.com) > Creations > 게임 ⋯ > Create Badge |
| 모바일에서 리더보드 보려고 휴대폰 최소 너비(DPI) 변경 | 기기 설정 변경은 안내하지 않는다. 필요한 값은 자체 ScreenGui HUD로 표시 (보강) |

## 검증 (Studio Play)
1. Play: 우측 상단에 Coins/Level 열이 뜨고 Output에 `[PlayerData]` 경고가 없다.
2. 발판 등 게임 동작으로 값을 올린다. 커맨드 바의 `require`는 별도 인스턴스라 실제 세션 데이터가 바뀌지 않는다.
3. Stop 후 다시 Play: 값 유지. API 접근 OFF로 Play: 로드 실패 경고, 기존 데이터가 덮이지 않음.
4. Test > Clients and Servers(2명)로 각자 값이 분리되는지 확인.
5. 배지는 한 번 받으면 다시 안 뜬다. 인벤토리에서 삭제 후 재시험(영상 방식). 게시된 게임에서 최종 확인.

## 출처 (@YellotStudio, ✔ = 화면 확인)
- 게임 파일 저장/불러오기: https://youtu.be/UbGSNdi3TDc
- ✔ 배지 만들기·지급: https://youtu.be/L65bkOWc8f0
- 모바일 리더보드: https://youtu.be/0AncrVPVfZ0
- ✔ 리더보드 데이터 저장: https://youtu.be/5CdhyHNNBWo
- ✔ 클릭커#1 골드·리더보드: https://youtu.be/gGTHx44Og0c
- 팀 저장: https://youtu.be/2M0BpuAA1yI
- ✔ RPG#4 무기·EXP: https://youtu.be/cVC075xUdUA
- ✔ RPG#6 킬 퀘스트: https://youtu.be/PEjgyk6F3A8
- ✔ 코드 시스템: https://youtu.be/fquW1LtkuOY
- ✔ API 서비스 켜기: https://youtu.be/t2AqlkXVsF8
- ✔ 레벨 제한 문: https://youtu.be/_kQPOWOFWZw
- 배지 보유자 아이템: https://youtu.be/NmWkEzXFU48
- 배지 보유자 문: https://youtu.be/3fNyI84gAdQ
- 발판 점수 3가지: https://youtu.be/1D-7HNdz5V8
- ✔ 레벨 달성 배지: https://youtu.be/bbjirfghlq0
- 초당 점프력 증가: https://youtu.be/th0QTSZfCA0
- 다음 레벨 문: https://youtu.be/nFHtq2ywipY

공식 문서 (2026-12-22 확인)
- https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits
- https://create.roblox.com/docs/cloud-services/data-stores/player-data-purchasing
- https://create.roblox.com/docs/production/publishing/badges
- https://create.roblox.com/docs/reference/engine/classes/BadgeService
