-- "남의 둥지에서 가져와 내 둥지에 넣기"의 소유권 규칙. 서버에서만 쓴다. 거리 판정은 호출하는 쪽이 한다.
local StealRules = {}
StealRules.__index = StealRules

function StealRules.new(config, clock)
	return setmetatable({
		lockTime = config and config.lockTime or 30, -- 둥지 잠금(초)
		clock = clock or os.clock,
		items = {}, -- [itemId] = { owner, carrier }
		carrying = {}, -- [userId] = itemId
		lockedUntil = {}, -- [userId] = 시각
	}, StealRules)
end

function StealRules:add(itemId, owner)
	self.items[itemId] = { owner = owner }
end

function StealRules:lock(userId)
	self.lockedUntil[userId] = self.clock() + self.lockTime
end

-- 남의 것을 하나만 들 수 있다.
function StealRules:take(userId, itemId)
	local item = self.items[itemId]
	if not item or item.carrier or item.owner == userId or self.carrying[userId] then return false end
	if (self.lockedUntil[item.owner] or 0) > self.clock() then return false end
	item.carrier = userId
	self.carrying[userId] = itemId
	return true
end

-- 놓치면(맞음·사망·접속 종료) 원래 주인에게 남는다. 돌려놓을 itemId를 돌려준다.
function StealRules:drop(userId)
	local itemId = self.carrying[userId]
	if not itemId then return nil end
	self.carrying[userId] = nil
	self.items[itemId].carrier = nil
	return itemId
end

-- 내 둥지에 도착. 소유권이 바뀌고 옛 주인을 돌려준다.
function StealRules:deposit(userId)
	local itemId = self.carrying[userId]
	if not itemId then return nil end
	local item = self.items[itemId]
	local previous = item.owner
	self.carrying[userId] = nil
	item.owner, item.carrier = userId, nil
	return itemId, previous
end

-- 접속 종료: 든 것은 놓고, 남이 들고 있던 내 것은 회수 불가가 되지 않게 함께 없앤다.
function StealRules:remove(userId)
	self:drop(userId)
	for itemId, item in self.items do
		if item.owner == userId then
			if item.carrier then self.carrying[item.carrier] = nil end
			self.items[itemId] = nil
		end
	end
	self.lockedUntil[userId] = nil
end

return StealRules
