---
name: roblox-security
description: "로블록스 보안·치트 방어: RemoteEvent/RemoteFunction 검증, 속도 제한, 서버 권한, 스피드·플라이 핵 대응, 네트워크 소유권, 비밀값·API 키 위치, 백도어 점검, 출시 전 보안 점검. exploit protection, anti-cheat, rate limit, server authority, secrets"
---
# 로블록스 보안 (방어)

## 언제 쓰나
- 새 `RemoteEvent`/`RemoteFunction`을 만들거나 고칠 때, 재화·아이템·정답 판정을 넣을 때, 외부 모델을 넣은 뒤, 출시 전 점검.
- 관련: 툴박스 모델 점검 절차 `roblox-3d-assets` 6절, 저장 `roblox-data-progression`, 결제 `roblox-monetization`, 플레이스 이동 `roblox-round-lobby`, 전투 판정 `roblox-combat-npc`.
- Rojo: `src/server` → ServerScriptService(비공개), `src/shared`·`src/client` → **클라이언트에 그대로 복제되고 디컴파일된다**.

## 기본 전제
클라이언트는 자기 화면의 모든 것을 바꾸고, 어떤 리모트든 아무 인자로 아무 때나 부를 수 있다. 서버가 자동으로 보증하는 것은 첫 인자 `player`뿐이다. 리모트는 명령이 아니라 **요청**이다.

| 클라이언트가 바꿀 수 있음 | 서버만 바꿀 수 있음 |
|---|---|
| LocalScript, 복제된 ModuleScript, GUI, 리모트 인자·횟수 | ServerScriptService, ServerStorage의 내용 |
| 자기 캐릭터 위치·속도, 소유권을 가진 비고정 파트 | leaderstats, Attribute의 서버 값 |
| `Touched`, `ProximityPrompt` 발생 | 서버가 만든 표(가격, 정답, 쿨다운) |

## 작업 순서
1. 리모트 목록을 만든다. 각각 "초당 1,000번 부르면?", "음수·빈 표·없는 이름이면?"을 적는다.
2. 인자를 줄인다. 가격·피해량·보상·정답 여부는 받지 않고 **무엇을 원하는지(ID)** 만 받는다.
3. 서버 처리 순서를 고정한다: 속도 제한 → 타입 → 허용 목록 → 상태(생존·거리·잔액·단계) → 변경. 변경 전에 yield하지 않는다.
4. 비고정 NPC·아이템은 `Parent` 지정 뒤 `SetNetworkOwner(nil)`. 고정(Anchored) 파트에 부르면 오류가 나고, 필요도 없다.
5. `Touched`/`ProximityPrompt` 보상은 서버에서 거리와 중복 지급을 다시 확인한다.
6. 경쟁 게임이면 이동 치트 대책을 고른다(아래).
7. 비밀값·정답·미공개 콘텐츠의 위치를 확인한다.
8. 백도어를 검색하고 "검증" 절을 실행한다.

## 코드 패턴

### 공용 검사 — ModuleScript `src/server/Guard.luau`
```lua
local Players = game:GetService("Players")

local Guard = {}
local buckets = {} -- [player][action] = { tokens, last }

-- 초당 rate회, 순간 최대 burst회
function Guard.allow(player: Player, action: string, rate: number, burst: number): boolean
	if player.Parent ~= Players then return false end
	local mine = buckets[player]
	if not mine then
		mine = {}
		buckets[player] = mine
	end
	local now = os.clock()
	local b = mine[action]
	if not b then
		b = { tokens = burst, last = now }
		mine[action] = b
	end
	b.tokens = math.min(burst, b.tokens + (now - b.last) * rate)
	b.last = now
	if b.tokens < 1 then return false end
	b.tokens -= 1
	return true
end

-- NaN·무한대·소수·범위 밖을 모두 거른다
function Guard.integer(v: any, min: number, max: number): boolean
	return type(v) == "number" and v >= min and v <= max and v % 1 == 0
end

function Guard.near(player: Player, target: BasePart, maxDistance: number): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not humanoid or humanoid.Health <= 0 then return false end
	return (root.Position - target.Position).Magnitude <= maxDistance -- NaN이면 false
end

Players.PlayerRemoving:Connect(function(player)
	buckets[player] = nil
end)

return Guard
```
`action`에는 코드에 적힌 상수만 넣는다. 클라이언트가 보낸 문자열을 키로 쓰면 표가 끝없이 커진다.

### 구매 요청 — Script `src/server/Shop.server.luau`
```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Guard = require(script.Parent.Guard)

local ITEMS = { Lantern = { price = 50 }, Magnifier = { price = 30 } } -- 가격은 서버에만
local buy = Instance.new("RemoteEvent")
buy.Name = "BuyItem"
buy.Parent = ReplicatedStorage

buy.OnServerEvent:Connect(function(player, itemId)
	if not Guard.allow(player, "buy", 2, 4) then return end
	if type(itemId) ~= "string" then return end
	local item = ITEMS[itemId]
	if not item then return end
	local stats = player:FindFirstChild("leaderstats")
	local coins = stats and stats:FindFirstChild("Coins")
	if not coins or coins.Value < item.price then return end
	if player:GetAttribute("Has" .. itemId) then return end
	coins.Value -= item.price
	player:SetAttribute("Has" .. itemId, true)
end)
```
- Instance 인자는 `typeof(x) == "Instance"`, `x:IsA(...)`, `x:IsDescendantOf(허용 폴더)`를 모두 확인한다.
- 표 인자는 필요한 키만 꺼내 타입을 보고, 길이 상한을 둔다. 통째로 저장하지 않는다.
- 클라이언트 히트박스(반응성이 필요할 때): 받는 것은 대상뿐. 피해량은 서버 상수, 서버에서 거리·쿨다운·생존·팀을 확인한다. 클라이언트가 보낸 `CFrame`도 서버 위치와 차이가 크면 거부한다.
- 서버 → 클라이언트 `InvokeClient`는 응답이 안 올 수 있으므로 중요한 흐름에 쓰지 않는다 (보강).

### 플랫폼 제한은 대책이 아니다
`RemoteEvent`는 클라이언트당 약 500회/초를 같은 종류끼리 공유하고, 초과분은 버리지 않고 **나중에 처리**한다(공식 문서). 행동별 제한은 직접 만든다. 화면 표시용 쿨다운은 서버 제한보다 약간 길게 잡아 정상 클릭이 거부되지 않게 한다.

## 이동 치트 (스피드·플라이·순간이동)
| 상황 | 선택 |
|---|---|
| 퍼즐·솔로 스토리 | 이동 감시 생략. 중요한 행동의 거리·단계만 검증 |
| 새 경쟁 게임(전투·레이싱) | `Workspace.AuthorityMode = Server` 우선 검토 |
| 기존 게임에서 서버 권한 전환이 어려움 | 아래 누적식 감시 |

서버 권한 모드는 `NextGenerationReplication`, `PlayerScriptsUseInputActionSystem`, `SignalBehavior = Deferred`, `UseFixedSimulation`, `StreamingEnabled`를 함께 켠다. 신호 순서·입력·스트리밍이 바뀌므로 복사본에서 전체 테스트 후 적용한다. 상점·보상 같은 게임 로직 검증은 여전히 필요하다.

누적식 감시 — ModuleScript `src/server/Movement.luau`, 서버 Script에서 한 번 `require`:
```lua
local Players = game:GetService("Players")
local Movement = {}
local exempt = {} -- [character] = 면제가 끝나는 시각
local STEP, SLACK, LIMIT = 0.5, 1.3, 25 -- 게임마다 실측해 조정

-- 서버가 이동시킬 때는 반드시 이 함수를 쓴다(대시·발판·라운드 이동)
function Movement.teleport(character: Model, cf: CFrame)
	exempt[character] = os.clock() + 1.5
	character:PivotTo(cf)
end

local function grounded(root: BasePart, character: Model): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	return workspace:Raycast(root.Position, Vector3.new(0, -6, 0), params) ~= nil
end

local function watch(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not root or not humanoid then return end
	local good, last, lastTime, debt = root.CFrame, root.Position, os.clock(), 0
	while character.Parent and humanoid.Health > 0 do
		task.wait(STEP)
		local now, pos = os.clock(), root.Position
		local moved = ((pos - last) * Vector3.new(1, 0, 1)).Magnitude -- 낙하는 세지 않는다
		if exempt[character] and now < exempt[character] or humanoid.SeatPart then
			debt, last, lastTime = 0, pos, now
			continue
		end
		-- WalkSpeed는 서버 값이다. 클라이언트가 바꾼 값은 복제되지 않는다.
		debt = math.max(0, debt + moved - humanoid.WalkSpeed * SLACK * (now - lastTime))
		if moved ~= moved or debt > LIMIT then
			character:PivotTo(good) -- 킥하지 않고 되돌린다
			debt, last = 0, good.Position
		else
			if debt == 0 and grounded(root, character) then good = root.CFrame end
			last = pos
		end
		lastTime = now
	end
	exempt[character] = nil
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(watch)
	if player.Character then task.spawn(watch, player.Character) end
end
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do task.spawn(onPlayer, player) end

return Movement
```
- 렉이 걸린 정상 플레이어도 걸린다. 처음에는 되돌리기 대신 로그만 남겨 수치를 잡는다.
- 플라이 검사(체공 시간)는 점프맵·낙하·사다리·엘리베이터에서 오탐이 많다. 영상 기준값은 최고 속도 25, 체공 3초이며 "게임에 맞게 고쳐야 한다"는 전제가 붙어 있다.
- 영구 밴은 이동 수치 하나로 하지 않는다. 명백한 위반만 `Players:BanAsync`, 이의 제기 방법을 함께 안내한다.

## 비밀값과 정답의 위치
| 값 | 위치 |
|---|---|
| 외부 API 키·토큰 | Creator Dashboard > Secrets → 서버에서 `HttpService:GetSecret("이름")`. 코드·DataStore·Git에 넣지 않는다 |
| 퍼즐 정답, 드롭 계산, 보상표 | `src/server` 또는 ServerStorage |
| 미공개 맵·이벤트 에셋 | 별도 비공개 게임. 라이브 플레이스에 넣으면 유출된다고 본다 |
| 다른 플레이스 접근 | Creator Dashboard의 Access Control for Places → `Secure within universe only` |

- 정답은 Attribute, 파트 이름, 비활성 GUI, 주석에도 남기지 않는다. 서버가 응답할 때도 푼 단계의 정보만 보낸다.
- `RunService:IsServer()`로 나눈 공용 모듈도 서버 부분까지 전부 복제된다. 파일을 나눈다.
- Secret은 로컬 테스트에서 `Can't find secret` 오류가 난다. Experience Settings > Security > Local Secrets에 테스트용 값을 넣는다.

## 백도어 점검
모델 삽입 직후 절차는 `roblox-3d-assets` 6절. 저장소와 플레이스 전체는 다음을 추가로 본다 (보강).
1. 저장소: `grep -rnE 'require\([0-9]|getfenv|setfenv|loadstring|HttpService|InsertService|string\.reverse' src`
2. Studio Find All로 같은 단어를 검색한다. `.rbxm`·플레이스에만 있는 스크립트는 저장소 grep에 안 잡힌다.
3. `ServerScriptService.LoadStringEnabled`는 꺼 둔다. Allow HTTP Requests도 안 쓰면 끈다.
4. 내가 만들지 않은 리모트가 실행 중 생기는지 Play 상태의 Explorer에서 확인한다.
5. 플러그인과 Team Create 편집 권한 목록을 확인한다.

## 함정
- LocalScript 안티치트는 지워지면 끝이다. 서버 검사만 센다.
- 리모트 이름 숨기기, 비밀 키 인자, 줄바꿈 문자 이름은 방어가 아니다.
- `coins >= price`만 확인하고 `price`를 클라이언트에서 받으면 음수 가격으로 돈이 늘어난다.
- `NaN` 비교는 항상 false다. `if n < min or n > max then return end`는 NaN을 통과시킨다. 통과 조건을 `n >= min and n <= max`로 쓴다.
- 속도 제한 표를 `PlayerRemoving`에서 지우지 않으면 메모리가 샌다.

## 영상 방식과 현재 방식 차이
| 영상 | 현재 |
|---|---|
| `tick()` | `os.clock()` |
| `RaycastFilterType.Blacklist` | `Exclude` |
| 속도 = 3축 거리 ÷ 시간, 1회 초과로 판정 | 수평 거리 + 누적(leaky bucket). 공식 문서 권고 |
| `hit`의 `PrimaryPart` 바로 접근 | nil·사망 확인 뒤 사용 |
| 클라이언트에게 위치를 물어 히트박스 생성(Ludius) | 받은 위치도 조작 가능. 서버 위치와 차이를 제한 |
| 직접 만든 이동 감시 | 경쟁 게임은 서버 권한 모드(2026-07-09 정식 공개) 먼저 검토 |

## 검증 (Studio)
1. Play → 클라이언트 보기에서 Command 창으로 **내 리모트**에 잘못된 값을 보낸다: 빈 인자, 빈 표, 음수, `0/0`, 없는 ID, 100회 반복. 서버 상태가 그대로이고 Output에 오류가 없어야 한다.
2. 클라이언트에서 아이템 파트를 옮겨 닿아 본다. 보상이 없어야 한다.
3. 이동 감시를 썼다면 점프·낙하·경사·탑승·리스폰·서버 텔레포트에서 되돌림이 없는지 본다.
4. 클라이언트 Explorer에서 ReplicatedStorage를 펼쳐 정답·키가 없는지 본다.
5. 예시 프로젝트는 `scripts/run-tests.ps1`로 서버 판정 테스트를 돌린다(Studio를 모두 닫은 상태).

## 출처 (✔ 화면 확인)
- ✔ GnomeCode https://youtu.be/2jvahdJnQRI · ✔ Roblox Studio in a Minute https://youtu.be/W7P5XUABNSg · ✔ Ludius https://youtu.be/vu-ZOoTjR-E · ✔ Driple Studios https://youtu.be/9iRK4QijLo4
- 공식(확인일 2026-12-22): [보안 원칙](https://create.roblox.com/docs/scripting/security/security-tactics) · [네트워크 소유권·이동 검증](https://create.roblox.com/docs/scripting/security/network-ownership) · [접근 제어](https://create.roblox.com/docs/scripting/security/access-control) · [서버 권한](https://create.roblox.com/docs/projects/server-authority) · [정식 공개 공지](https://devforum.roblox.com/t/4727993) · [RemoteEvent 제한](https://create.roblox.com/docs/reference/engine/classes/RemoteEvent) · [Secrets](https://create.roblox.com/docs/cloud-services/secrets)
- 문서 불일치: 네트워크 소유권 문서는 서버 권한을 아직 베타로 적지만, 공지는 2026-07-09 전체 공개다.
