# 대기열·파티 텔레포트 코드

배치와 규칙은 [SKILL.md](SKILL.md)의 B절. 두 파일 모두 로비 플레이스의 서버에 둔다.

### 텔레포트 — ModuleScript `src/server/PartyTeleport.luau`
```lua
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")

local PartyTeleport = {}
local traveling: { [Player]: number } = {} -- 재시도 횟수
local MAX_RETRY = 3

function PartyTeleport.isTraveling(player: Player) return traveling[player] ~= nil end

local function call(placeId: number, group: { Player }, options: TeleportOptions): boolean
	for attempt = 1, MAX_RETRY do
		local present = {}
		for _, player in group do
			if player.Parent == Players then table.insert(present, player) end
		end
		if #present == 0 then return false end
		local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, placeId, present, options)
		if ok then return true end
		warn(("텔레포트 실패 %d/%d: %s"):format(attempt, MAX_RETRY, tostring(err)))
		task.wait(attempt)
	end
	return false
end

-- 새 GUID = 새 예약 서버. 같은 ID를 다시 쓰면 같은 서버로 간다.
function PartyTeleport.send(placeId: number, group: { Player }): boolean
	local options = Instance.new("TeleportOptions")
	options.ReservedServerId = HttpService:GenerateGUID(false)
	options:SetTeleportData({ partySize = #group }) -- 클라이언트에 보이는 값. 재화·권한 금지
	for _, player in group do traveling[player] = 0 end
	local ok = call(placeId, group, options)
	if not ok then
		for _, player in group do traveling[player] = nil end
	end
	return ok
end

-- 호출은 성공했지만 개인별로 실패한 경우: 같은 options로 다시 보내 일행과 합류시킨다
TeleportService.TeleportInitFailed:Connect(function(player, result, message, placeId, options)
	local tries = traveling[player]
	if tries == nil then return end
	local retryable = result == Enum.TeleportResult.Flooded or result == Enum.TeleportResult.Failure
	if not retryable or tries >= MAX_RETRY then
		warn("텔레포트 포기:", player.UserId, result.Name, message)
		traveling[player] = nil -- 다시 줄을 설 수 있다
		return
	end
	traveling[player] = tries + 1
	task.wait(if result == Enum.TeleportResult.Flooded then 15 else 1)
	if player.Parent == Players and not call(placeId, { player }, options) then
		traveling[player] = nil
	end
end)

Players.PlayerRemoving:Connect(function(player) traveling[player] = nil end)

return PartyTeleport
```

### 대기열 — `src/server/Queue.server.luau`
```lua
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PartyTeleport = require(script.Parent.PartyTeleport)

local MATCH_PLACE_ID = 0 -- 실제 Place ID
local FULL_WAIT = 5 -- 정원이 차면 남은 시간을 여기까지 줄인다

local leave = Instance.new("RemoteEvent")
leave.Name = "LeaveQueue"
leave.Parent = ReplicatedStorage

local pads = {} -- [zone] = { left, busy }
for _, zone in CollectionService:GetTagged("QueueZone") do
	pads[zone] = { left = zone:GetAttribute("WaitTime") or 20, busy = false }
end
local zoneOf: { [Player]: BasePart } = {}

local function occupants(zone: BasePart, max: number, taken: { [Player]: BasePart }): { Player }
	local group = {}
	for _, part in workspace:GetPartsInPart(zone) do
		local character = part:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		if player and not taken[player] and #group < max and not PartyTeleport.isTraveling(player) then
			taken[player] = zone -- 발판이 겹쳐도 한 곳에만 속한다
			table.insert(group, player)
		end
	end
	return group
end

leave.OnServerEvent:Connect(function(player)
	local zone = zoneOf[player]
	local exit = zone and zone:FindFirstChild("Exit")
	if exit and player.Character and not PartyTeleport.isTraveling(player) then
		player.Character:PivotTo(exit.CFrame + Vector3.new(0, 4, 0))
	end
end)

while true do
	task.wait(1)
	local taken = {}
	for zone, pad in pads do
		if pad.busy then continue end
		local max = zone:GetAttribute("MaxPlayers") or 4
		local waitTime = zone:GetAttribute("WaitTime") or 20
		local group = occupants(zone, max, taken)
		if #group == 0 then
			pad.left = waitTime
		else
			pad.left -= 1
			if #group >= max then pad.left = math.min(pad.left, FULL_WAIT) end
		end
		zone:SetAttribute("Count", #group)
		zone:SetAttribute("Left", math.max(pad.left, 0))
		if #group > 0 and pad.left <= 0 then
			pad.busy = true
			task.spawn(function()
				PartyTeleport.send(MATCH_PLACE_ID, group)
				pad.left, pad.busy = waitTime, false
			end)
		end
	end
	zoneOf = taken
end
```
