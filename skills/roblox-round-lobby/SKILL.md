---
name: roblox-round-lobby
description: "라운드제·로비 대기열 제작: 인터미션, 카운트다운, 생존자·승자 판정, 중도 입장·이탈 처리, 대기 발판 인원·타이머, 나가기 버튼, 예약 서버 파티 텔레포트와 실패 재시도. round system, intermission, lobby queue, matchmaking, ReservedServerId"
---
# 라운드·로비 대기열

## 언제 쓰나
- 한 서버 안에서 대기 → 경기 → 로비를 반복하거나, 로비에서 인원을 모아 별도 플레이스로 보낼 때.
- 방당 인원·방장·이탈·재접속 룰은 `roblox-room-rules`에서 먼저 정한다.
- 관련: 맵 투표와 동점 처리 `roblox-obby-builder`(reference.md), 텔레포트 로딩·스토리 연출 `roblox-story-horror`, 저장·보상 `roblox-data-progression`, 접근 제어 `roblox-security`, UI `roblox-gui-ui`.

| 구조 | 고르는 기준 |
|---|---|
| A. 한 서버 라운드 | 모두가 같은 경기, 짧은 라운드, 관전 가능 |
| B. 로비 + 예약 서버 | 파티별로 독립된 경기(방탈출·스토리·공포) |

Rojo: 서버 코드 `src/server`, 상태 표시 `src/client`. 맵 원본은 `ServerStorage`에 둔다(ReplicatedStorage에 두면 클라이언트가 미리 볼 수 있다).

## A. 한 서버 라운드

### Studio 배치
1. `Workspace.Lobby`: 바닥 + `SpawnLocation`(전원의 기본 스폰).
2. `ServerStorage.Maps.<맵>`: Model 안에 `Spawns` 폴더, 투명·Anchored·CanCollide 해제 파트 여러 개.
3. `StarterGui.StatusGui`(ScreenGui, `ResetOnSpawn = false`) > `StatusLabel`(TextLabel) > LocalScript.
4. 상태 이름과 끝나는 시각은 서버가 `workspace` Attribute로 쓴다.

### 서버 — `src/server/Round.server.luau`
```lua
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local MIN_PLAYERS, INTERMISSION, ROUND_TIME, RESULT_TIME = 2, 15, 120, 5
local maps = ServerStorage:WaitForChild("Maps"):GetChildren()
assert(#maps > 0, "ServerStorage.Maps가 비어 있습니다")

local function setPhase(name: string, seconds: number?)
	workspace:SetAttribute("PhaseEnds", if seconds then workspace:GetServerTimeNow() + seconds else 0)
	workspace:SetAttribute("Phase", name)
end

-- keepGoing이 false가 되면 일찍 끝낸다. 시간을 다 채우면 true.
local function waitPhase(seconds: number, keepGoing: () -> boolean): boolean
	local deadline = os.clock() + seconds
	while os.clock() < deadline do
		if not keepGoing() then return false end
		task.wait(0.25)
	end
	return true
end

local function enough() return #Players:GetPlayers() >= MIN_PLAYERS end

local function playRound(map: Model, connections: { RBXScriptConnection })
	map.Parent = workspace
	local spawns = (map:FindFirstChild("Spawns") :: Instance):GetChildren()
	local alive: { [Player]: boolean } = {}
	local index = 0
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not character or not humanoid or humanoid.Health <= 0 then continue end
		index += 1
		local point = spawns[(index - 1) % #spawns + 1] :: BasePart
		character:PivotTo(point.CFrame + Vector3.new(0, 4, 0))
		alive[player] = true
		-- 죽으면 새 캐릭터가 체력 100으로 생기므로, 종료 시 체력 검사로는 탈락을 알 수 없다
		local function out() alive[player] = nil end
		table.insert(connections, humanoid.Died:Connect(out))
		table.insert(connections, player.CharacterRemoving:Connect(out))
	end
	table.insert(connections, Players.PlayerRemoving:Connect(function(player)
		alive[player] = nil
	end))

	setPhase("경기 중", ROUND_TIME)
	waitPhase(ROUND_TIME, function() return next(alive) ~= nil end)
	-- 마지막 1인 승리 게임이면 위 조건을 "남은 인원 2명 이상"으로 바꾼다

	local winners = {}
	for player in alive do table.insert(winners, player) end
	return winners
end

while true do
	setPhase("플레이어를 기다리는 중")
	while not enough() do task.wait(0.5) end

	setPhase("준비", INTERMISSION)
	if not waitPhase(INTERMISSION, enough) then continue end -- 인원이 빠지면 다시 대기

	local map = maps[math.random(#maps)]:Clone()
	local connections = {}
	local ok, result = pcall(playRound, map, connections)
	for _, connection in connections do connection:Disconnect() end
	if ok then
		for _, player in result do
			-- 보상은 여기 서버에서 한 번만 지급한다
			player:SetAttribute("Wins", (player:GetAttribute("Wins") or 0) + 1)
		end
		setPhase(if #result > 0 then "생존 " .. #result .. "명" else "생존자 없음", RESULT_TIME)
	else
		warn("라운드 오류:", result)
		setPhase("라운드를 다시 준비합니다", RESULT_TIME)
	end
	task.wait(RESULT_TIME)

	for _, player in Players:GetPlayers() do
		task.spawn(player.LoadCharacterAsync, player) -- 로비 SpawnLocation으로
	end
	task.wait(1)
	map:Destroy()
end
```
`pcall`로 감싼 이유: 맵 하나의 설정 실수로 반복문이 멈추면 서버 전체가 로비에 갇힌다.

### 화면 — LocalScript (`StatusLabel` 안)
```lua
local label = script.Parent
while true do
	local left = math.ceil((workspace:GetAttribute("PhaseEnds") or 0) - workspace:GetServerTimeNow())
	local phase = workspace:GetAttribute("Phase") or ""
	label.Text = if left > 0 then ("%s %d"):format(phase, left) else phase
	task.wait(0.2)
end
```
끝나는 시각만 보내므로 매초 복제할 필요가 없고, 중간에 들어온 사람도 바로 맞는 시간을 본다.

### 입장·이탈 규칙
| 상황 | 처리 |
|---|---|
| 경기 중 입장 | `alive`에 없으므로 로비 대기. 필요하면 관전 제공 |
| 경기 중 사망·리셋 | `Died` 또는 `CharacterRemoving`에서 제외, 로비로 리스폰 |
| 경기 중 퇴장 | `PlayerRemoving`에서 제외. 전원 탈락이면 즉시 종료 |
| 인터미션 중 인원 부족 | 카운트다운 취소 후 대기 |
| 텔레포트 순간 캐릭터 없음 | 이번 라운드 제외. `CharacterAdded:Wait()`로 반복문을 멈추지 않는다 |

## B. 로비 대기열 + 예약 서버

### Studio 배치
1. 시작 플레이스 = 로비. Asset Manager > Places에서 경기 플레이스를 추가하고 ID를 복사한다.
2. 경기 플레이스의 최대 인원을 대기 발판 최대 인원 이상으로 설정한다. 작으면 일부가 못 들어간다.
3. 대기 발판마다 투명 파트 `Zone`(Anchored, CanCollide 해제, CanQuery 켬, 캐릭터 높이까지)에 태그 `QueueZone`, Attribute `MaxPlayers`(number), `WaitTime`(number). 자식 파트 `Exit`는 바깥 바닥에 둔다.
4. 발판 위 `BillboardGui`가 Attribute `Count`, `Left`를 표시한다. 나가기 버튼은 `RemoteEvent` `LeaveQueue`를 인자 없이 보낸다.
5. Creator Dashboard > Audience > Access Settings > Access Control for Places를 `Secure within universe only`로 둔다.

### 서버 코드
[reference.md](reference.md)의 두 파일을 만든다.
- `src/server/PartyTeleport.luau`: 파티마다 새 `ReservedServerId`(GUID)를 만들어 `TeleportAsync` 호출. 호출 오류는 최대 3회 재시도, 개인별 실패(`TeleportInitFailed`)는 **같은 options**로 다시 보내 일행과 합류시킨다.
- `src/server/Queue.server.luau`: 1초마다 발판 안 인원을 세고 카운트다운, 정원이 차면 5초로 단축, 0이 되면 이동.

매초 발판 안을 다시 세므로 퇴장·사망·걸어 나감을 따로 처리할 명단이 없다. 최소 인원이 필요하면 `#group == 0`을 `#group < min`으로 바꾸고 화면에도 최소 인원을 표시한다.

### 경기 플레이스
- 예약 서버 확인: `game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0`.
- 일행이 따로 도착한다. 첫 입장 후 `player:GetJoinData().TeleportData.partySize`만큼 모이거나 **20초가 지나면** 시작한다. 값이 없거나 이상하면(숫자 아님, 최대 인원 초과) 시간 기준만 쓴다. 전원 도착만 기다리면 한 명의 실패로 경기가 멈춘다.
- 종료 후 로비 복귀는 `TeleportAsync(LOBBY_PLACE_ID, players)`. VIP 서버에서 온 일행을 같은 VIP 서버로 돌려보내려면 `VipServerId`를 쓴다.
- 재접속 허용: `ReservedServerId`를 UserId 키로 저장했다가 같은 ID로 보낸다. 끝난 경기의 ID는 지운다.

### 여러 로비 서버를 묶는 매칭
동시 접속이 적으면 하지 않는다. 필요해지면 `MemoryStoreService:GetQueue`로 `AddAsync` → `ReadAsync` → 처리 → `RemoveAsync`. 읽은 항목은 기본 30초 숨겨지며 그 안에 지우지 못하면 다시 나온다. 전부 `pcall`.

## 함정
- 종료 시 `Humanoid.Health > 0`으로 승자를 뽑으면 죽고 리스폰한 사람이 이긴다. 라운드 시작 명단에서 빼는 방식만 쓴다.
- `BoolValue.Changed`에 텔레포트를 붙이고 다른 스레드가 타이머를 돌리면 순서 버그가 난다(영상에서도 `InRound`를 true로 바꾸지 않아 이동이 안 됐다). 한 반복문에서 순서대로 처리한다.
- `for`의 끝값을 0으로 두면 1초 더 기다린다. 끝나는 시각 방식이면 생기지 않는다.
- 라운드마다 연결한 이벤트를 끊지 않으면 누적된다.
- 인원 제한 50: `TeleportAsync` 한 번에 50명까지, 단체 이동은 같은 게임(universe) 안에서만.
- 예약 서버 옵션(`ReservedServerId`, `VipServerId`, `ServerInstanceId` 등)은 하나만 설정한다. 둘 이상이면 오류.
- 배포된 대기열 모델(두 영상이 링크)은 원본을 넣기 전 스크립트 점검이 필요하다(`roblox-security`). 이 스킬의 코드로 대체할 수 있어 받지 않았다.

## 영상 방식과 현재 방식 차이
| 영상 | 현재 |
|---|---|
| `TeleportOptions.ShouldReserveServer = true` | 지원 종료 표시(deprecated). `ReservedServerId = HttpService:GenerateGUID(false)` |
| `player:LoadCharacter()` | `LoadCharacterAsync()` |
| `wait`, `spawn`, `HumanoidRootPart.CFrame =` | `task.wait`, `task.spawn`, `PivotTo` |
| `StringValue`에 매초 문구 쓰기 | Attribute로 단계와 끝나는 시각만 |
| 맵을 ReplicatedStorage에 보관 | ServerStorage |
| Studio에서는 텔레포트 테스트 불가 | Test/Team Test에서 `TeleportAsync` 가능. 단 Test에서는 `PrivateServerId`가 비고 VIP 이동은 실패한다 |
| 경기 플레이스를 공개로 설정 | 접근 제어를 `Secure within universe only`로 |
| 발판을 멀리 떨어뜨려 중복 가입 방지 | 거리와 함께 서버에서 한 사람당 한 발판만 인정 |

## 검증
1. Test 탭에서 서버 + 클라이언트 2~3명. 한 명이 경기 중 죽는다 → 승자 수에서 빠진다.
2. 인터미션 중 한 명을 닫는다 → 대기로 돌아간다. 경기 중 전원 탈락 → 즉시 결과.
3. 맵 하나에서 `Spawns`를 지워 본다 → 경고 후 다음 라운드가 이어진다.
4. 세 라운드 반복 뒤 Workspace에 맵 복제본이 남지 않는다.
5. 대기열: 입장 시 카운트다운, 나가면 초기화, 정원이 차면 5초로 감소, 나가기 버튼, 두 발판 동시 사용.
6. 게시 후 실서버에서 2명으로 이동해 같은 `PrivateServerId`인지, 로비로 돌아오는지 확인한다.

## 출처 (✔ 화면 확인)
- ✔ GnomeCode https://youtu.be/oEWoyT-GBZY · ✔ Neon Times https://youtu.be/GSDwG0D1HKo · ✔ PineappleDev https://youtu.be/E2nFsr22A1M · ✔ 노페어 https://youtu.be/3C5ucxY97aI · ✔ TheDevKing https://youtu.be/ESzmiC_AzLw · Reactive Dev https://youtu.be/O_RPKmsRXY0
- 공식(확인일 2026-12-22): [플레이스 이동](https://create.roblox.com/docs/projects/teleport) · [예약·VIP 서버](https://create.roblox.com/docs/projects/teleport-private-servers) · [TeleportOptions](https://create.roblox.com/docs/reference/engine/classes/TeleportOptions) · [TeleportService](https://create.roblox.com/docs/reference/engine/classes/TeleportService) · [Player](https://create.roblox.com/docs/reference/engine/classes/Player) · [MemoryStore 대기열](https://create.roblox.com/docs/cloud-services/memory-stores/queue)
