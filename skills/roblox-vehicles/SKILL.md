---
name: roblox-vehicles
description: "로블록스 자동차·탈것 제작: VehicleSeat, 바퀴 모터와 조향, 서스펜션 스프링, A-Chassis에 차체 얹기, 자동차 소환 GUI, 네트워크 소유권. keywords: car, vehicle, chassis, HingeConstraint, SpringConstraint, suspension, spawner, A-Chassis"
---
# 자동차 만들기

## 언제 쓰나
- 운전할 수 있는 차, 차 소환 메뉴, 레이싱·오픈월드 이동 수단.
- 관련: `roblox-part-gimmicks`(움직이는 발판, Constraint 기초), `roblox-3d-assets`(차체 메시, 무료 모델 점검), `roblox-gui-ui`(소환 메뉴 화면), `roblox-data-progression`(보유 차량 저장), `roblox-security`.

## 방식 고르기
| 방식 | 맞는 경우 | 주의 |
|---|---|---|
| 직접 조립(아래) | 동작을 이해하고 고쳐야 할 때, 단순한 차 | 스프링·토크 튜닝 필요 |
| A-Chassis(Novena, 화면은 6C) | 기어·ABS·계기판 있는 실차 느낌 | Toolbox 모델. 스크립트가 많아 점검 필수 |
| AutoVehicle 플러그인(옐롯 2022) | 바퀴 4개 + 발판으로 빨리 확인 | 외부 플러그인. 현재 배포·동작 여부 미확인 |

외부 모델은 넣기 전에 Creator Store의 제작자를 확인하고, `require(숫자)`, `loadstring`, `getfenv`, `HttpService`를 Ctrl+Shift+F로 찾는다. 이름만 같은 복제품이 많다. 실제 차 브랜드 모델은 상표·저작권 문제가 있으니 상업용 게임에 쓰지 않는다.

## 작업 순서: 직접 조립
구조: Model `Car`(PrimaryPart = `Base`, 앞면이 차의 앞) > `Base`, `VehicleSeat`, Folder `Parts`, Folder `Constraints`.
1. `Base`(차대) 판을 만든다. 앞 방향은 Properties나 Show Orientation으로 확인하고, `VehicleSeat`의 앞면을 같은 쪽으로 돌린다.
2. 네 모서리마다 아래 블록 `Hub`와 그 위 블록 `Mount`. 앞쪽 둘은 Hub 바깥에 `Knuckle` 블록을 하나 더 둔다(조향용).
3. 바퀴 4개: Cylinder, Size 예 `1, 3, 3`(영상 화면 값). CustomPhysicalProperties나 재질로 마찰을 높인다. 영상은 재질을 Rubber로 바꿔 미끄럼을 줄였다.
4. 연결:

| 연결 | Constraint | 설정 |
|---|---|---|
| Base ↔ Mount, Base ↔ VehicleSeat, Base ↔ 차체 | WeldConstraint | |
| Mount ↔ Hub | SpringConstraint + PrismaticConstraint | 둘 다 같은 Attachment 한 쌍 사용. 축은 세로 |
| Hub ↔ Knuckle (앞) | HingeConstraint | `ActuatorType = Servo`, 축은 세로 |
| Knuckle ↔ 바퀴(앞), Hub ↔ 바퀴(뒤) | HingeConstraint | 축은 좌우. 굴리는 바퀴는 `Motor`, 나머지는 `None` |

5. Prismatic이 없으면 바퀴가 옆으로 흔들린다. Prismatic의 `LimitsEnabled`를 켜고 위아래 이동 폭을 막는다.
6. 모터 힌지는 **네 바퀴의 Attachment 축을 같은 쪽**으로 맞춘다. 좌우가 반대면 서로 싸워 제자리에서 돈다.
7. Mount, Hub, Knuckle은 `CanCollide = false`. Base와 각 바퀴 사이에 NoCollisionConstraint.
8. Constraint는 전부 `Constraints` 폴더로 옮긴다. 마지막에 모든 파트 Anchored 해제.
9. Model에 Tag `Vehicle`, Attribute `WheelRadius`(1.5), `SteerAngle`(30), `SteerSign`(1). 최고 속도는 VehicleSeat의 `MaxSpeed`(studs/s).

### 스프링 값 정하기 (보강)
차 무게에서 계산해 시작점을 잡는다. 커맨드 바에서 Car를 선택하고 실행한다.
```lua
local car = game.Selection:Get()[1]
local mass = 0
for _, p in car:GetDescendants() do
	if p:IsA("BasePart") and not p.Massless then mass += p:GetMass() end
end
local sag = 0.5 -- 서 있을 때 눌리는 길이(studs)
local k = mass / 4 * workspace.Gravity / sag
print(`Stiffness {math.round(k)}  Damping {math.round(0.8 * math.sqrt(k * mass / 4))}  FreeLength = 지금 간격 + {sag}`)
```
- 통통 튀면 Damping을 올리고, 바닥에 닿으면 Stiffness나 FreeLength를 올린다. 떨리면 둘 다 낮춘다.
- 영상 화면의 직접 조립 차는 Damping 500, FreeLength 1에서 시작했고 Stiffness 25,000은 과했다고 말한다. 차 무게가 다르면 그대로 쓸 수 없다.
- `HingeConstraint.MotorMaxTorque`와 `MotorMaxAcceleration`이 출발 가속과 제동을 정한다. 뒤집히면 토크, 가속을 낮춘다.

### A-Chassis에 차체 얹기
1. 차체 모델은 바퀴가 몸통과 **분리된 것**이어야 한다. 하나로 합쳐진 메시는 못 쓴다.
2. 모델 구조: `DriveSeat`, `A-Chassis Tune`, `Body`, `Misc`, `Wheels`(FL, FR, RL, RR).
3. Alt+Shift로 앞바퀴 둘, 뒷바퀴 둘을 함께 골라 차체 휠 위치로 옮기고 Scale로 크기를 맞춘다.
4. 차체 파트를 `Body`로 옮긴다. Anchored 유지, `CanCollide`는 끈다(좌석에 닿아야 탑승된다).
5. `DriveSeat`를 운전석 위치로 옮긴다. 앞 방향은 돌리지 않는다.
6. 림 모델은 각 바퀴 파트 아래 `Parts`로 넣고 바퀴의 위치 값을 복사해 맞춘다. 원래 바퀴 파트는 `Transparency = 1`.
7. 섀시는 실행 시 스스로 용접하고 앵커를 푸는 구조다. 직접 앵커를 풀지 않는다(풀었다가 바퀴가 사라지는 장면이 영상에 있다).
8. 화면의 기본 조작: W/S 가감속, A/D 조향, E/Q 기어, M 변속 방식, P 핸드브레이크, T TCS, Y ABS. 성능은 `A-Chassis Tune` 모듈에서 조정.

## 코드 패턴

### 주행 (Script, `src/server/Vehicles.server.luau`)
차마다 스크립트를 넣지 않고 Tag로 한 번에 처리한다.
```lua
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local function setup(car: Model)
	if not car:IsDescendantOf(workspace) then return end -- ServerStorage의 원본 제외
	local seat = car:FindFirstChildWhichIsA("VehicleSeat", true)
	local folder = car:FindFirstChild("Constraints")
	if not seat or not folder then return warn("[Vehicle] 구조 오류:", car:GetFullName()) end

	local motors, steers = {}, {}
	for _, c in folder:GetChildren() do
		if c:IsA("HingeConstraint") then
			if c.ActuatorType == Enum.ActuatorType.Motor then table.insert(motors, c)
			elseif c.ActuatorType == Enum.ActuatorType.Servo then table.insert(steers, c) end
		end
	end

	local function throttle()
		local omega = seat.MaxSpeed / (car:GetAttribute("WheelRadius") or 1.5) * seat.ThrottleFloat -- rad/s
		for _, m in motors do m.AngularVelocity = omega end
	end
	local function steer()
		local angle = (car:GetAttribute("SteerAngle") or 30) * (car:GetAttribute("SteerSign") or 1) * seat.SteerFloat
		for _, s in steers do s.TargetAngle = angle end
	end
	seat:GetPropertyChangedSignal("ThrottleFloat"):Connect(throttle)
	seat:GetPropertyChangedSignal("SteerFloat"):Connect(steer)

	-- 운전자에게 물리 소유권을 준다. 동승자가 먼저 앉아도 조작이 늦지 않게
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local humanoid = seat.Occupant
		local player = humanoid and Players:GetPlayerFromCharacter(humanoid.Parent)
		if player then
			local owner = car:GetAttribute("OwnerUserId")
			if owner and owner ~= player.UserId then
				humanoid.Sit = false -- 주인만 운전
				return
			end
			seat:SetNetworkOwner(player)
		elseif not seat.Anchored then
			seat:SetNetworkOwnershipAuto()
		end
	end)
end

CollectionService:GetInstanceAddedSignal("Vehicle"):Connect(setup)
for _, car in CollectionService:GetTagged("Vehicle") do setup(car) end
```
A-Chassis는 자체 스크립트가 있으므로 `Vehicle` 태그를 붙이지 않는다. 대신 주인 확인(`Occupant` 검사)은 따로 연결한다.

### 소환 (Script, `src/server/VehicleSpawner.server.luau`)
차 원본은 `ServerStorage.Vehicles`, 이름·설명·이미지·가격은 `src/shared/VehicleCatalog.luau`에 `return { Jeep = { order = 1, text = "...", image = "rbxassetid://...", price = 0 } }` 형태로 둔다.
```lua
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Catalog = require(RS:WaitForChild("Shared").VehicleCatalog)
local PlayerData = require(script.Parent.PlayerData) -- roblox-data-progression

local COOLDOWN = 3
local carOf, lastSpawn = {}, {}
local remote = Instance.new("RemoteFunction")
remote.Name, remote.Parent = "SpawnVehicle", RS

local function despawn(player)
	if carOf[player] then carOf[player]:Destroy() end
	carOf[player] = nil
end

-- name이 nil이면 삭제만 한다
remote.OnServerInvoke = function(player, name)
	if name == nil then despawn(player) return true end
	local info = type(name) == "string" and Catalog[name]
	local template = info and ServerStorage.Vehicles:FindFirstChild(name)
	local data = PlayerData.get(player)
	if not template or not data then return false, "없는 차량" end
	if info.price > 0 and not (data.vehicles or {})[name] then return false, "구매하지 않은 차량" end
	if os.clock() - (lastSpawn[player] or -COOLDOWN) < COOLDOWN then return false, "잠시 후 다시" end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 or humanoid.SeatPart then
		return false, "지금은 소환할 수 없습니다"
	end

	local boxCF, size = template:GetBoundingBox()
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.zAxis
	local ignore = { character, carOf[player] }
	local ray = RaycastParams.new()
	ray.FilterDescendantsInstances = ignore
	local ahead = root.Position + look * (size.Z / 2 + 6)
	local ground = workspace:Raycast(ahead + Vector3.new(0, 5, 0), Vector3.new(0, -30, 0), ray)
	if not ground then return false, "앞에 땅이 없습니다" end

	local target = CFrame.lookAlong(ground.Position + Vector3.new(0, size.Y / 2 + 1, 0), look)
	local overlap = OverlapParams.new()
	overlap.FilterDescendantsInstances = ignore
	overlap.RespectCanCollide = true
	if #workspace:GetPartBoundsInBox(target, size, overlap) > 0 then return false, "자리가 좁습니다" end

	lastSpawn[player] = os.clock()
	despawn(player) -- 한 사람당 한 대
	local car = template:Clone()
	car:SetAttribute("OwnerUserId", player.UserId)
	car:PivotTo(target * boxCF:ToObjectSpace(template:GetPivot()))
	car.Parent = workspace
	carOf[player] = car
	return true
end

Players.PlayerRemoving:Connect(function(player)
	despawn(player)
	lastSpawn[player] = nil
end)
```
메뉴(LocalScript): Catalog를 `order`로 정렬해 이름·설명·이미지를 보여주고, 다음 버튼은 `index = index % #list + 1`, 소환 버튼은 `SpawnVehicle:InvokeServer(list[index].name)`. 화면 구성은 `roblox-gui-ui` reference.md 9절.

## 함정·자주 나는 오류
- `AngularVelocity = 속도`만 넣으면 뒤로 못 가고 멈추지도 않는다. `ThrottleFloat`(-1~1)을 곱한다. 조향도 `SteerFloat`를 곱한다.
- 왼쪽 키에 오른쪽으로 꺾임: Servo 축이 뒤집힌 것. Attachment를 돌리거나 `SteerSign = -1`.
- 차가 흩어짐: 용접 누락. 안 움직임: 어딘가 Anchored가 남았거나 토크 부족.
- 좌석에 못 앉음: 차체의 충돌이 좌석을 막고 있다.
- 클라이언트가 소유한 차의 위치·속도·Touched는 믿을 수 없다. 레이스는 서버가 체크포인트 순서와 구간 최소 시간을 검사한다.
- 소환 스크립트를 GUI 안에 두면 플레이어 수만큼 복제되고, 차 전환 때마다 버튼 이벤트가 쌓인다(옐롯 화면 코드 구조). 서버 스크립트 하나로 둔다.

## 영상 방식과 현재 방식 차이
| 영상 | 현재 |
|---|---|
| StarterGui 안의 Script가 ServerStorage를 읽어 소환 | LocalScript + RemoteFunction + 서버 검증 |
| `Model:MoveTo` + 고정 오프셋 `(0, 0, -10)` | 바라보는 방향, 지면, 빈 공간 확인 후 `PivotTo` |
| `Throttle`, `Steer` | `ThrottleFloat`, `SteerFloat` (구 속성은 deprecated) |
| `pairs(GetChildren())`, 자동차 번호 IntValue | 일반 반복문, Catalog의 `order` |
| AutoVehicle 화면 기본값: MaxSpeed 100, MaxSteerAngle 30, SuspensionStiffness 10000, Damping 500, Height 3.5, Torque 2000, TireGrip 0.7 | 직접 조립의 참고값으로만 |

## 검증 (Studio Play, 위 코드는 Studio 실행 전)
1. 차를 바닥에서 2 studs 띄워 Play: 스프링이 1~2초 안에 안정되고 바퀴가 떨리지 않는다.
2. W/S/A/D 각각의 방향, 키를 놓으면 감속.
3. 서버 + 클라이언트 2명: 동승자가 먼저 타도 운전자 조작이 즉시 반응, 남의 차 운전석은 거부.
4. 소환 연타, 벽 앞, 절벽 끝, 탑승 중, 없는 이름: 모두 거부. 퇴장하면 차가 사라진다.
5. 터치 기기 에뮬레이터에서 조작 가능 여부.

## 출처 (✔ = 화면 확인)
- ✔ Yellot, 나만의 자동차 만들기: https://youtu.be/CUs0p7j2A7M
- ✔ Yellot, 자동차 불러오는 GUI: https://youtu.be/N-xW1A6JYPU
- ✔ NoobusDaNoob, 서스펜션 자동차: https://youtu.be/Fq-NMprRehY
- ✔ A-Chassis Tuner(채널), A-Chassis 6C에 차체 얹기: https://youtu.be/RFYQ57GF0SA
- 공식(2026-12-22 확인): https://create.roblox.com/docs/physics/network-ownership , https://create.roblox.com/docs/reference/engine/classes/VehicleSeat , https://create.roblox.com/docs/reference/engine/classes/SpringConstraint
