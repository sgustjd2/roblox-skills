---
name: roblox-part-gimmicks
description: "파트 기믹 만들 때: 움직이는/회전하는/사라지는 파트, 터치 버튼, 텔레포트, 컨베이어, 속도·점프 파트, 사다리. Roblox moving platform, spinner, fading part, button, teleport, conveyor, speed pad"
---
# 로블록스 파트 기믹

## 언제 쓰나
파트가 움직이거나 밟으면 반응해야 할 때.
관련: `roblox-studio-basics`, `roblox-obby-builder`(킬 파트·체크포인트), `roblox-luau-scripting`, `roblox-gui-ui`.

## 작업 순서
1. 파트를 만들고 이름을 붙인다. 고정 파트는 `Anchored = true`.
2. 스크립트를 파트마다 넣지 말고, **Tag**(Properties > Tags, 보강)를 붙여 서버 Script 하나로 처리한다. 예시 프로젝트에서는 `src/server/Gimmicks.server.luau` (Rojo가 ServerScriptService.Server에 넣음). 값은 파트 Attribute로 조정한다.
3. 물리로 움직이는 기믹(좌우 이동, 타는 회전판)은 Constraint를 Studio에서 조립한다(아래).
4. Play에서 직접 밟아 확인하고, 2인 테스트로 상대 화면도 확인한다.

### 좌우·상하로 움직이는 발판 (PrismaticConstraint)
- 모델 구성: `anchor` 파트(Anchored, 투명 가능) + 발판(Anchored **false**). PrimaryPart는 anchor.
- 각 파트에 Attachment를 만들고 이동 방향으로 Attachment의 Axis를 맞춘다. PrismaticConstraint: `ActuatorType = Servo`, `LimitsEnabled = true`, `Speed` 약 10, `ServoMaxForce` 1,000,000 이상, 이동 거리 25~30 studs.
- `TargetPosition`을 왕복시킨다(코드 아래, 태그 `Slider`). 처음에 발판이 처지거나 흔들리면 힘·축 방향을 확인.

### 타는 회전 파트 (HingeConstraint)
- 받침(Anchored) 위에 회전판(Anchored false). 양쪽 Attachment의 Axis가 회전축(위쪽)을 향하게 한다.
- HingeConstraint: `ActuatorType = Motor`, `AngularVelocity` 1~2, `MotorMaxTorque` 100000 수준, `MotorMaxAcceleration` 기본값(inf) 가능.
- 공전하는 팔: 두 번째 파트를 회전판에 WeldConstraint로 붙이고 팔은 `Transparency = 1`, `CanCollide = false`.

### 컨베이어
- Anchored 파트의 `AssemblyLinearVelocity`를 한 번 설정(코드 아래). 화살표 표현은 파트에 Attachment 2개 + `Beam`, `TextureSpeed`로 흐르게 한다.

### 사다리
- `TrussPart`(Insert Object에서 TrussPart)를 쓰면 바로 오를 수 있다. 1 stud 간격 파트 쌓기도 가능. 밧줄 모양은 장식 파트 안에 투명 TrussPart를 겹친다.

## 코드 패턴
서버 Script(`src/server/Gimmicks.server.luau`). 태그: `Slider`(PrismaticConstraint에 붙임), `Spinner`, `Fader`, `Button`, `Teleporter`, `Conveyor`, `SpeedPad`, `JumpPad`.
```lua
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local function each(tag, setup)
	for _, item in CollectionService:GetTagged(tag) do
		task.spawn(setup, item)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(setup)
end

local function humanoidOf(hit)
	local character = hit:FindFirstAncestorOfClass("Model")
	local player = character and Players:GetPlayerFromCharacter(character)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if player and humanoid and humanoid.Health > 0 then
		return humanoid, player, character
	end
end

local function setSolid(part, solid)
	part.Transparency = solid and 0 or 1
	part.CanCollide = solid
	part.CanTouch = solid
end

-- 왕복 발판
each("Slider", function(slider)
	local distance = slider:GetAttribute("Distance") or 25
	local forward = true
	while slider.Parent do
		slider.TargetPosition = forward and distance or 0
		forward = not forward
		task.wait(distance / slider.Speed + 1)
	end
end)

-- 타지 않는 장식·장애물 회전(Anchored). 타야 하면 HingeConstraint 사용
each("Spinner", function(part)
	local speed = math.rad(part:GetAttribute("DegreesPerSecond") or 90)
	RunService.Heartbeat:Connect(function(dt)
		part.CFrame *= CFrame.Angles(0, speed * dt, 0)
	end)
end)

-- 주기적으로 사라졌다 나타남. 파트마다 Offset을 다르게 주면 순서가 생긴다
each("Fader", function(part)
	task.wait(part:GetAttribute("Offset") or 0)
	while part.Parent do
		task.wait(part:GetAttribute("OnTime") or 3)
		for i = 1, 20 do
			part.Transparency = i / 20
			task.wait(0.05)
		end
		setSolid(part, false)
		task.wait(part:GetAttribute("OffTime") or 3)
		setSolid(part, true)
	end
end)

-- 밟으면 대상 파트가 나타남/사라짐. 버튼 자식 ObjectValue "Target"
each("Button", function(button)
	local target = button:WaitForChild("Target").Value
	local busy = false
	button.Touched:Connect(function(hit)
		if busy or not humanoidOf(hit) then return end
		busy = true
		local was = target.CanCollide
		setSolid(target, not was)
		task.wait(button:GetAttribute("Duration") or 5)
		setSolid(target, was)
		busy = false
	end)
end)

-- 텔레포트. 자식 ObjectValue "Destination". 도착지는 다른 텔레포터 위를 피한다
local cooling = {}
each("Teleporter", function(pad)
	local destination = pad:WaitForChild("Destination").Value
	pad.Touched:Connect(function(hit)
		local _, player, character = humanoidOf(hit)
		if not player or cooling[player] then return end
		cooling[player] = true
		character:PivotTo(destination.CFrame + Vector3.new(0, 4, 0))
		task.wait(1)
		cooling[player] = nil
	end)
end)

-- 컨베이어: 파트의 앞(LookVector) 방향
each("Conveyor", function(part)
	part.Anchored = true
	part.AssemblyLinearVelocity = part.CFrame.LookVector * (part:GetAttribute("Speed") or 20)
end)

-- 속도 파트 (기본 WalkSpeed 16)
each("SpeedPad", function(pad)
	pad.Touched:Connect(function(hit)
		local humanoid = humanoidOf(hit)
		if not humanoid or humanoid:GetAttribute("Boosted") then return end
		humanoid:SetAttribute("Boosted", true)
		local old = humanoid.WalkSpeed
		humanoid.WalkSpeed = pad:GetAttribute("Speed") or 40
		task.wait(pad:GetAttribute("Duration") or 3)
		humanoid.WalkSpeed = old
		humanoid:SetAttribute("Boosted", nil)
	end)
end)

-- 점프 파트 (기본 JumpPower 50). 값 0이면 점프 금지 구역
each("JumpPad", function(pad)
	pad.Touched:Connect(function(hit)
		local humanoid = humanoidOf(hit)
		if not humanoid then return end
		humanoid.UseJumpPower = true
		humanoid.JumpPower = pad:GetAttribute("Power") or 100
	end)
end)
```
`JumpPad`는 값이 유지된다. 구역을 벗어날 때 되돌리려면 `Power = 50`인 파트를 뒤에 둔다.

### 다른 place로 보내기 / 전원 이동
서버에서만 한다. GUI 버튼으로 요청받으면 RemoteEvent `OnServerEvent`에서 조건(라운드 상태, 권한, 쿨다운)을 검증하고, 목적지는 클라이언트가 보낸 값을 쓰지 않는다.
```lua
local TeleportService = game:GetService("TeleportService")
local ok, err = pcall(function()
	TeleportService:TeleportAsync(placeId, { player })
end)
if not ok then warn(err) end
```
- 전원 이동은 서버에서 `for _, p in Players:GetPlayers()`로 `PivotTo`. LocalScript에서 다른 플레이어를 옮겨도 복제되지 않는다.
- 다른 게임(universe)으로 보내기는 Game Settings의 third-party teleport 허용이 필요할 수 있다(미확인). Studio의 Test/Team Test에서도 `TeleportAsync`를 시험할 수 있지만 제한이 있으므로 최종 확인은 게시 후 실제 클라이언트에서 한다.

## 함정·자주 나는 오류
- `Touched`는 여러 번 연속 발생한다 → 플레이어/파트별 디바운스.
- Anchored 파트를 CFrame/Tween으로 움직이면 위에 탄 캐릭터가 따라가지 않는다 → Constraint 사용.
- 반대로 Constraint 발판을 Anchored로 두면 안 움직인다.
- 컨베이어 속도는 월드 좌표다. 고정 벡터를 쓰면 파트를 돌려도 방향이 안 바뀐다.
- 사라진 파트에 `CanCollide`만 끄고 `CanTouch`를 두면 이벤트가 계속 온다.
- 캐릭터 위치·속도는 클라이언트 소유라 조작 가능하다. 보상·통과 판정은 서버에서 다시 확인.

## 영상 방식과 현재 방식
| 영상 방식 | 현재 방식 |
|---|---|
| `wait()` / `.connect` / `findFirstChild` | `task.wait()` / `:Connect` / `FindFirstChild` |
| `while wait() do part.Velocity = ... end` | Anchored 파트에 `AssemblyLinearVelocity` 1회 |
| 파트마다 Script 복사 | Tag + 서버 Script 1개 (보강) |
| `if part2.Name == ...` 이름 의존 | ObjectValue / Attribute |
| LocalScript에서 버튼으로 캐릭터 이동 | 서버 검증 후 `PivotTo` |
| 전원 이동을 FireAllClients로 처리 | 서버에서 직접 이동 |
| `TeleportService:Teleport` | `TeleportAsync` + `pcall` |
| Humanoid `JumpPower`만 설정 | `UseJumpPower = true` 먼저 |

## 검증
- 발판: 올라타면 같이 이동하고, 여러 번 왕복해도 어긋나지 않는다.
- 회전판: 탄 채로 돌고 받침은 고정.
- Fader/Button: 사라지면 통과, 복구되면 다시 밟힌다. 연타해도 꼬이지 않는다.
- Teleporter: 한 번만 이동하고 왕복 루프가 없다.
- Conveyor: 파트를 90도 돌려도 앞 방향으로 밀린다.
- Speed/Jump: 죽고 다시 태어나면 기본값.

## 출처
✔ = 화면 캡처로 확인
- https://youtu.be/F7zfwDprK7k ✔
- https://youtu.be/OoHg1yfkyYY ✔
- https://youtu.be/WTL3Fhg61Eg ✔
- https://youtu.be/0tKysaaI7cQ ✔
- https://youtu.be/aSqmYXAY6RA ✔
- https://youtu.be/xQ3NlvQ-DDg ✔
- https://youtu.be/TBCloIG0J7g ✔
- https://youtu.be/Nvo-Lmahz30 ✔
- https://youtu.be/H1QyO5uezyE ✔
- https://youtu.be/LOsMNMLrkRw ✔
- https://youtu.be/znKW9P9uF7k (자막만. 화면 캡처 실패)
- https://youtu.be/Rw5cbXgGW8A
- https://youtu.be/PIFYAQbyW0k
