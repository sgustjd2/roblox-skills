# 타워디펜스 코드 (Luau)

영상 기법을 현재 방식으로 다시 작성한 것. Studio에서 실행 검증 전이므로 [SKILL.md](SKILL.md)의 검증 목록으로 확인한다.
RemoteEvent는 `ReplicatedStorage.Remotes` 폴더에 만든다: `Place`, `Upgrade`, `Sell`, `Wave`, `Draw`(RemoteFunction).

## 1. 설정 모듈 `src/shared/TdConfig.luau` (ModuleScript)
```lua
return {
	StartCash = 500, MaxTowers = 20, SpawnInterval = 1, WaveDelay = 5, ClearReward = 100,
	Mobs = { -- 키 = ReplicatedStorage.Mobs 모델 이름
		Blue = { health = 150, speed = 6, castleDamage = 10, reward = 50 },
		Boss = { health = 1000, speed = 4, castleDamage = 500, reward = 500 },
	},
	Waves = {
		{ { mob = "Blue", count = 5 } },
		{ { mob = "Blue", count = 7 }, { mob = "Boss", count = 1 } },
	},
	Towers = { -- 키 = ReplicatedStorage.Units 모델 이름. range는 반지름(stud)
		Soldier = {
			shopPrice = 300, placeCost = 300, shotCoin = 1,
			levels = { -- cost = 이 레벨로 올리는 비용, sell = 이 레벨의 판매가
				{ damage = 45, cooldown = 1, range = 30, cost = 0, sell = 50 },
				{ damage = 45, cooldown = 0.8, range = 35, cost = 250, sell = 100 },
				{ damage = 50, cooldown = 0.8, range = 35, cost = 300, sell = 200 },
			},
		},
	},
}
```

플레이어 입장 시 서버에서 `leaderstats` 폴더를 만든다. 게임 Place는 IntValue `Cash = StartCash`, 로비 Place는 IntValue `Coins`(저장값).

## 2. 충돌 그룹 `src/server/TdCollision.server.luau`
```lua
local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")

for _, name in { "Players", "Mobs", "Towers" } do
	PhysicsService:RegisterCollisionGroup(name)
end
for _, pair in { { "Mobs", "Mobs" }, { "Mobs", "Players" }, { "Mobs", "Towers" }, { "Players", "Towers" } } do
	PhysicsService:CollisionGroupSetCollidable(pair[1], pair[2], false)
end

local function assign(model: Instance, group: string)
	local function apply(d: Instance)
		if d:IsA("BasePart") then d.CollisionGroup = group end
	end
	for _, d in model:GetDescendants() do apply(d) end
	model.DescendantAdded:Connect(apply)
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(c) assign(c, "Players") end)
	if player.Character then assign(player.Character, "Players") end
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do onPlayer(p) end
workspace:WaitForChild("Mobs").ChildAdded:Connect(function(m) assign(m, "Mobs") end)
workspace:WaitForChild("Towers").ChildAdded:Connect(function(m) assign(m, "Towers") end)
```

## 3. 웨이브와 이동 `src/server/WaveService.server.luau`
```lua
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.TdConfig)
local castle = workspace.Castle
local mobFolder = workspace.Mobs

local points = workspace.Waypoints:GetChildren()
table.sort(points, function(a, b) return tonumber(a.Name) < tonumber(b.Name) end)

local function runMob(name: string)
	local stats = Config.Mobs[name]
	local mob = RS.Mobs[name]:Clone()
	local hum = mob:FindFirstChildOfClass("Humanoid")
	hum.MaxHealth, hum.Health, hum.WalkSpeed = stats.health, stats.health, stats.speed
	mob:SetAttribute("Progress", 0)
	mob:PivotTo(points[1].CFrame + Vector3.yAxis * 3)
	mob.Parent = mobFolder
	mob.PrimaryPart:SetNetworkOwner(nil) -- 멈칫 방지
	hum.Died:Connect(function() task.delay(0.5, mob.Destroy, mob) end)

	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
	local anim = mob:FindFirstChild("Animation")
	if anim then
		local track = animator:LoadAnimation(anim)
		track.Looped = true
		track:Play()
	end

	for i = 2, #points do
		repeat
			if not mob.Parent or hum.Health <= 0 then return end
			hum:MoveTo(points[i].Position)
			local reached = hum.MoveToFinished:Wait() -- 8초 초과 시 false
		until reached
		mob:SetAttribute("Progress", i)
	end
	if hum.Health <= 0 then return end
	castle:SetAttribute("Health", math.max(0, castle:GetAttribute("Health") - stats.castleDamage))
	mob:Destroy()
end

local function lost() return castle:GetAttribute("Health") <= 0 end

task.wait(5)
for number, wave in Config.Waves do
	RS.Remotes.Wave:FireAllClients(number)
	for _, group in wave do
		for _ = 1, group.count do
			if lost() then break end
			task.spawn(runMob, group.mob)
			task.wait(Config.SpawnInterval)
		end
	end
	while #mobFolder:GetChildren() > 0 and not lost() do task.wait(0.5) end
	if lost() then break end
	task.wait(Config.WaveDelay)
end

if lost() then
	mobFolder:ClearAllChildren()
	workspace:SetAttribute("Result", "Lose")
else
	workspace:SetAttribute("Result", "Win") -- 저장 서비스가 이 변화를 보고 ClearReward를 1회 지급
end
```
영상은 타이머가 끝나면 다음 웨이브를 시작한다(몹이 남아도 진행). 위 코드는 전멸 대기 방식. 원하면 `while` 줄을 타이머 대기로 바꾼다.
몹이 수백 마리면 Humanoid 대신 서버 경로 진행값 + 클라이언트 렌더링을 검토(보강).

## 4. 배치, 공격, 업그레이드 `src/server/TowerService.server.luau`
```lua
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Config = require(RS.Shared.TdConfig)
local towers, mobs, noPlace = workspace.Towers, workspace.Mobs, workspace.NoPlace

local function cashOf(p: Player): IntValue
	return p:WaitForChild("leaderstats"):WaitForChild("Cash") :: IntValue
end

local function groundAt(pos: Vector3): Vector3?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude = { towers, mobs, noPlace }
	for _, p in Players:GetPlayers() do
		if p.Character then table.insert(exclude, p.Character) end
	end
	params.FilterDescendantsInstances = exclude
	local hit = workspace:Raycast(pos + Vector3.yAxis * 5, -Vector3.yAxis * 20, params)
	return hit and hit.Normal.Y > 0.9 and hit.Position or nil
end

local function blocked(pos: Vector3): boolean
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { noPlace }
	if #workspace:GetPartBoundsInBox(CFrame.new(pos), Vector3.new(3, 10, 3), params) > 0 then return true end
	for _, t in towers:GetChildren() do
		local d = t:GetPivot().Position - pos
		if Vector2.new(d.X, d.Z).Magnitude < 4 then return true end
	end
	return false
end

RS.Remotes.Place.OnServerEvent:Connect(function(player, name, pos)
	if type(name) ~= "string" or typeof(pos) ~= "Vector3" then return end
	if not (pos.Magnitude < 1e5) then return end -- NaN, inf 차단
	local def = Config.Towers[name]
	-- 저장 서비스가 장착 목록을 Attribute로 넣는다: player:SetAttribute("Equip_Soldier", true)
	if not def or not player:GetAttribute("Equip_" .. name) then return end

	local count = 0
	for _, t in towers:GetChildren() do
		if t:GetAttribute("Owner") == player.UserId then count += 1 end
	end
	local cash = cashOf(player)
	if count >= Config.MaxTowers or cash.Value < def.placeCost then return end
	local ground = groundAt(pos)
	if not ground or blocked(ground) then return end

	cash.Value -= def.placeCost -- 검사부터 생성까지 yield 없음
	local tower = RS.Units[name]:Clone()
	tower:SetAttribute("Owner", player.UserId)
	tower:SetAttribute("Level", 1)
	tower:SetAttribute("TotalDamage", 0)
	local _, size = tower:GetBoundingBox()
	tower:PivotTo(CFrame.new(ground + Vector3.yAxis * (size.Y / 2)))
	tower.PrimaryPart.Anchored = true
	tower.Parent = towers
end)

local function owned(player: Player, tower: unknown): Model?
	if typeof(tower) ~= "Instance" or tower.Parent ~= towers then return nil end
	if tower:GetAttribute("Owner") ~= player.UserId then return nil end
	return tower :: Model
end

RS.Remotes.Upgrade.OnServerEvent:Connect(function(player, instance)
	local tower = owned(player, instance)
	if not tower then return end
	local level = tower:GetAttribute("Level")
	local nextStats = Config.Towers[tower.Name].levels[level + 1]
	local cash = cashOf(player)
	if not nextStats or cash.Value < nextStats.cost then return end
	cash.Value -= nextStats.cost
	tower:SetAttribute("Level", level + 1)
end)

RS.Remotes.Sell.OnServerEvent:Connect(function(player, instance)
	local tower = owned(player, instance)
	if not tower then return end
	cashOf(player).Value += Config.Towers[tower.Name].levels[tower:GetAttribute("Level")].sell
	tower:Destroy()
end)

-- 공격: 타워별 Script 복제 대신 루프 하나
local nextShot: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any

local function firstInRange(pos: Vector3, range: number): Model?
	local best, bestProgress = nil, -1
	for _, mob in mobs:GetChildren() do
		local hum = mob:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			local d = mob:GetPivot().Position - pos
			local progress = mob:GetAttribute("Progress")
			if Vector2.new(d.X, d.Z).Magnitude <= range and progress > bestProgress then
				best, bestProgress = mob, progress
			end
		end
	end
	return best
end

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	for _, tower in towers:GetChildren() do
		if now < (nextShot[tower] or 0) then continue end
		local def = Config.Towers[tower.Name]
		local stats = def.levels[tower:GetAttribute("Level")]
		local pos = tower:GetPivot().Position
		local mob = firstInRange(pos, stats.range)
		if not mob then continue end
		nextShot[tower] = now + stats.cooldown

		local at = mob:GetPivot().Position
		tower:PivotTo(CFrame.lookAt(pos, Vector3.new(at.X, pos.Y, at.Z)))
		local hum = mob:FindFirstChildOfClass("Humanoid") :: Humanoid
		local dealt = math.min(stats.damage, hum.Health)
		hum:TakeDamage(dealt)
		tower:SetAttribute("TotalDamage", tower:GetAttribute("TotalDamage") + dealt)

		local owner = Players:GetPlayerByUserId(tower:GetAttribute("Owner"))
		if owner then
			local reward = def.shotCoin
			if hum.Health <= 0 then reward += Config.Mobs[mob.Name].reward end -- 죽은 몹은 다시 타게팅 안 됨
			cashOf(owner).Value += reward
		end
	end
end)
```
공격 애니메이션과 총구 파티클(`emitter:Emit(10)`)은 `TotalDamage` 변화를 보고 클라이언트에서 재생하면 가볍다. 애니메이션 길이가 쿨타임보다 길면 `AdjustSpeed`로 맞춘다(영상 1.5배).

## 5. 배치 미리보기 (클라이언트, `src/client/`)
핵심만:
```lua
local UIS = game:GetService("UserInputService")
local camera = workspace.CurrentCamera

local function pointerHit(screen: Vector2, ignore: { Instance }): Vector3?
	local ray = camera:ViewportPointToRay(screen.X, screen.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local result = workspace:Raycast(ray.Origin, ray.Direction * 500, params)
	return result and result.Position
end
```
- PC: `RenderStepped`에서 `pointerHit(UIS:GetMouseLocation(), ...)`로 미리보기 갱신, `InputBegan`의 `MouseButton1`(gameProcessed 제외)로 `Place:FireServer(name, pos)`.
- 모바일: `UIS.TouchTapInWorld:Connect(function(screenPos, processed) ... end)`. 여기의 좌표는 `ScreenPointToRay`를 쓴다.
- 미리보기 파트는 `Anchored = true, CanCollide = false, CanQuery = false`.
- 확정, 취소, 슬롯 재클릭 시 RenderStepped 연결을 `Disconnect`하고 미리보기를 지운다.

## 6. 뽑기 (로비, `src/server/`)
```lua
local RS = game:GetService("ReplicatedStorage")
local PolicyService = game:GetService("PolicyService")

-- 확률 표시 UI도 이 표를 읽는다(ReplicatedStorage에 둔다)
local Draw = { price = 300, weights = { { "Special1", 50 }, { "Special2", 25 }, { "Special3", 15 }, { "Special4", 9 }, { "Special5", 1 } } }

local total = 0
for _, e in Draw.weights do total += e[2] end
assert(total == 100, "뽑기 확률 합이 100이 아님")

local rng = Random.new()
local function roll(): string
	local r = rng:NextNumber(0, total)
	for _, e in Draw.weights do
		r -= e[2]
		if r <= 0 then return e[1] end
	end
	return Draw.weights[#Draw.weights][1]
end

RS.Remotes.Draw.OnServerInvoke = function(player)
	-- Coins를 Robux로 살 수 있게 만들 때 필수. 조회 실패는 제한으로 처리
	local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
	if not ok or info.ArePaidRandomItemsRestricted then return nil end
	local coins = player.leaderstats.Coins
	if coins.Value < Draw.price then return nil end
	coins.Value -= Draw.price
	local unit = roll()
	-- 중복도 개수로 쌓는다(지불하고 아무것도 못 받는 결과 금지)
	player:SetAttribute("Own_" .. unit, (player:GetAttribute("Own_" .. unit) or 0) + 1)
	return unit
end
```
Attribute 이름은 영문/숫자/밑줄만 되므로 유닛 키는 영문으로 짓고, 표시 이름은 설정에 따로 둔다(영상은 한글 모델 이름).
상점 구매와 장착도 같은 원칙: 서버가 `type(name)=="string"`, 설정에 존재, 소유 여부, 잔액, 장착 5개 제한을 확인한다.

## 7. 로비 텔레포트 (`src/server/`)
```lua
local TeleportService = game:GetService("TeleportService")

local function startMatch(placeId: number, queue: { Player })
	if #queue == 0 then return end
	local options = Instance.new("TeleportOptions")
	options.ReservedServerId = game:GetService("HttpService"):GenerateGUID(false)
	local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, placeId, queue, options)
	if not ok then warn("teleport failed", err) end -- 대기열 유지, 재시도 안내
end

TeleportService.TeleportInitFailed:Connect(function(player, result, message)
	warn(player.Name, result, message)
end)
```
게임 종료 후 로비 복귀: `TeleportService:TeleportAsync(LOBBY_PLACE_ID, { player })`(서버, pcall). 로비 버튼은 RemoteEvent로 요청만 보낸다.

## 8. 저장
- 저장 대상: 영구 코인, 보유 유닛(개수), 장착 목록(순서 있는 배열). 매치 Cash는 저장하지 않는다.
- `GetAsync`/`UpdateAsync`는 `pcall` + 재시도 3회. 로드에 실패한 플레이어는 저장하지 않는다(빈 값 덮어쓰기 방지).
- `PlayerRemoving`과 `game:BindToClose`에서 저장. 로비와 게임 Place는 같은 DataStore 이름/키를 쓴다.
- Place 이동 직후 이전 값이 읽힐 수 있으므로 텔레포트 전에 먼저 저장하고, 증감은 `UpdateAsync` 안에서 한다(보강).
- TeleportData는 클라이언트가 바꿀 수 있으므로 재화/소유 정보 전달에 쓰지 않는다(보강).
