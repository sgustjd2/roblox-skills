# 긴 코드 ([SKILL.md](SKILL.md) 참조)

## 저장되는 leaderstats (ServerScriptService > Script)
조건: 게임을 Publish하고 File > Experience Settings > Security > Enable Studio Access to API Services. 라이브 데이터를 건드리지 않게 테스트용 경험에서 한다.

```lua
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local store = DataStoreService:GetDataStore("PlayerStats")
local loaded = {} -- 로드에 성공한 플레이어만 저장(기존 데이터 덮어쓰기 방지)

Players.PlayerAdded:Connect(function(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local coin = Instance.new("IntValue")
	coin.Name = "Coin"
	coin.Parent = stats
	stats.Parent = player

	local ok, data = pcall(store.GetAsync, store, tostring(player.UserId))
	if ok then
		coin.Value = data or 0
		loaded[player] = true
	else
		warn("load failed", player.UserId, data)
	end
end)

local function save(player)
	if not loaded[player] then return end
	local value = player.leaderstats.Coin.Value
	local ok, err = pcall(store.SetAsync, store, tostring(player.UserId), value)
	if not ok then warn("save failed", player.UserId, err) end
end

Players.PlayerRemoving:Connect(function(player)
	save(player)
	loaded[player] = nil
end)

game:BindToClose(function() -- 서버 종료 시 저장(보강)
	for _, player in Players:GetPlayers() do
		save(player)
	end
end)
```
재시도, 세션 잠금, 여러 값 테이블 저장은 데이터 전용 스킬에서 다룬다.

## NPC 왕복 순찰 (NPC 모델 안 Script)
```lua
local PathfindingService = game:GetService("PathfindingService")
local npc = script.Parent
local humanoid = npc:WaitForChild("Humanoid")
local root = npc:WaitForChild("HumanoidRootPart")
root:SetNetworkOwner(nil) -- 서버가 물리 담당(보강)

local points = { workspace:WaitForChild("Finish"), workspace:WaitForChild("Start") }
local path = PathfindingService:CreatePath({
	AgentRadius = 2,
	AgentHeight = 5,
	AgentCanJump = true,
	Costs = { Water = 20, Neon = 10 }, -- 가능하면 피함
})

local function walkTo(goal: Vector3)
	local ok = pcall(path.ComputeAsync, path, root.Position, goal)
	if not ok or path.Status ~= Enum.PathStatus.Success then return end
	for _, waypoint in path:GetWaypoints() do
		if waypoint.Action == Enum.PathWaypointAction.Jump then
			humanoid.Jump = true
		end
		humanoid:MoveTo(waypoint.Position)
		if not humanoid.MoveToFinished:Wait() then return end -- 막히면 다음 순회에서 재계산
	end
end

while humanoid.Health > 0 do
	for _, point in points do
		walkTo(point.Position)
		task.wait(0.5)
	end
end
```
- 움직이는 장애물은 `path.Blocked`에서 앞쪽 waypoint가 막혔을 때 재계산한다.
- 걷기 애니메이션: Play 중 자기 캐릭터의 `Animate` 스크립트에서 run/walk AnimationId를 확인하고, 서버에서 `humanoid:FindFirstChildOfClass("Animator"):LoadAnimation(anim)`으로 재생한다. `Humanoid:LoadAnimation`은 쓰지 않는다. 애니메이션은 게임 소유자 또는 Roblox 것만 재생된다 (보강).

## 플레이어 자동 이동 (StarterCharacterScripts > LocalScript)
위 `walkTo`를 그대로 쓰고 `npc = script.Parent`, `SetNetworkOwner` 줄과 순찰 루프를 지운 뒤 `walkTo(workspace:WaitForChild("Finish").Position)`를 호출한다. StreamingEnabled에서는 먼 목적지가 클라이언트에 없을 수 있다.

## PathfindingModifier
Anchored=true, CanCollide=false인 파트에 넣고 `Label="DangerZone"`, `Costs = { DangerZone = math.huge }`로 구역을 막는다. `PassThrough=true`면 문 같은 장애물을 통과하는 경로를 허용한다.
