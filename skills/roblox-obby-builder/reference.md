# 점프맵 서버 코드

## 스테이지 저장·선택·스킵 (`src/server/Stages.server.luau`)
준비: `Workspace.Checkpoints`에 Anchored 파트 `0..n`, API Services 켜기. 선택 GUI와 스킵 버튼은 LocalScript(`src/client`)에서 만든다.
```lua
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SKIP_PRODUCT_ID = 0 -- 본인 Developer Product ID
local store = DataStoreService:GetDataStore("StageSave_v1")
local checkpoints = workspace:WaitForChild("Checkpoints")
local LAST = #checkpoints:GetChildren() - 1
local data = {} -- [player] = { stage, selected, receipts, loaded }

local stageSelect = Instance.new("RemoteEvent")
stageSelect.Name = "StageSelect"
stageSelect.Parent = ReplicatedStorage

local function teleport(player)
	local d, character = data[player], player.Character
	local point = d and checkpoints:FindFirstChild(tostring(d.selected))
	if character and point then
		character:PivotTo(point.CFrame + Vector3.new(0, 4, 0))
	end
end

local function setStage(player, stage)
	local d = data[player]
	d.stage, d.selected = stage, stage
	player.leaderstats.Stage.Value = stage
end

local function save(player)
	local d = data[player]
	if not d or not d.loaded then return false end -- 로드 실패 데이터로 덮어쓰지 않음
	return (pcall(function()
		store:UpdateAsync(tostring(player.UserId), function(old)
			old = old or { stage = 0, receipts = {} }
			old.stage = math.max(old.stage, d.stage)
			for id in d.receipts do old.receipts[id] = true end -- ponytail: 영수증 무제한 누적, 많아지면 오래된 것 정리
			return old
		end)
	end))
end

local function onPlayer(player)
	local ok, saved = pcall(store.GetAsync, store, tostring(player.UserId))
	local d = { stage = 0, selected = 0, receipts = {}, loaded = ok }
	if ok and saved then
		d.stage, d.selected, d.receipts = saved.stage, saved.stage, saved.receipts or {}
	end
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local value = Instance.new("IntValue")
	value.Name = "Stage"
	value.Value = d.stage
	value.Parent = stats
	stats.Parent = player
	data[player] = d
	player.CharacterAdded:Connect(function()
		task.defer(teleport, player)
	end)
	if player.Character then teleport(player) end
end

for _, point in checkpoints:GetChildren() do
	point.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		local d = player and data[player]
		local humanoid = d and hit.Parent:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 and tonumber(point.Name) == d.stage + 1 then
			setStage(player, d.stage + 1)
		end
	end)
end

stageSelect.OnServerEvent:Connect(function(player, stage)
	local d = data[player]
	if not d or type(stage) ~= "number" or stage % 1 ~= 0 then return end
	if stage < 0 or stage > d.stage then return end -- 도달한 곳까지만
	d.selected = stage
	teleport(player)
end)

MarketplaceService.ProcessReceipt = function(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local d = player and data[player]
	if not d or not d.loaded or info.ProductId ~= SKIP_PRODUCT_ID then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if not d.receipts[info.PurchaseId] then
		if d.stage >= LAST then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		d.receipts[info.PurchaseId] = true
		setStage(player, d.stage + 1)
		teleport(player)
	end
	if save(player) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do task.spawn(onPlayer, player) end
Players.PlayerRemoving:Connect(function(player)
	save(player)
	data[player] = nil
end)
game:BindToClose(function()
	for player in data do save(player) end
end)
```
다른 상품을 팔면 새 `ProcessReceipt`를 만들지 말고 이 함수에 분기를 추가한다.

## 라운드·랜덤 맵·투표 (`src/server/Round.server.luau`)
준비: `ServerStorage.Maps`의 각 모델에 `Spawn` 파트와 `Victory` 파트. 로비에 SpawnLocation.
```lua
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local maps = ServerStorage:WaitForChild("Maps"):GetChildren()
local status = Instance.new("StringValue") -- 클라이언트 GUI가 표시
status.Name = "RoundStatus"
status.Parent = ReplicatedStorage
local vote = Instance.new("RemoteEvent")
vote.Name = "MapVote"
vote.Parent = ReplicatedStorage

local votes, voting = {}, false
vote.OnServerEvent:Connect(function(player, index)
	if voting and type(index) == "number" and maps[index] then
		votes[player] = index -- 1인 1표(덮어쓰기)
	end
end)

local function countdown(label, seconds)
	for t = seconds, 1, -1 do
		status.Value = label .. " " .. t
		task.wait(1)
	end
end

local function pickMap()
	local count, best, ties = {}, 0, {}
	for _, i in votes do count[i] = (count[i] or 0) + 1 end
	for i = 1, #maps do
		local n = count[i] or 0
		if n > best then best, ties = n, { i } elseif n == best then table.insert(ties, i) end
	end
	return maps[ties[math.random(#ties)]]
end

while true do
	votes, voting = {}, true
	countdown("투표", 15)
	voting = false

	local map = pickMap():Clone()
	map.Parent = workspace
	local won = {}
	map.Victory.Touched:Connect(function(hit)
		local player = Players:GetPlayerFromCharacter(hit.Parent)
		if player and not won[player] then
			won[player] = true
			-- 보상 지급은 여기(서버)에서만
		end
	end)
	for _, player in Players:GetPlayers() do
		if player.Character then
			player.Character:PivotTo(map.Spawn.CFrame + Vector3.new(0, 4, 0))
		end
	end
	countdown("남은 시간", 60)
	map:Destroy()
	for _, player in Players:GetPlayers() do
		task.spawn(player.LoadCharacterAsync, player)
	end
end
```
