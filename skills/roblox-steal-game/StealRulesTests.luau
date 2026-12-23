local StealRules = require(game.ServerScriptService.Server.StealRules)

local function setup()
	local now = { t = 0 }
	local r = StealRules.new({ lockTime = 30 }, function() return now.t end)
	r:add("egg", 1)
	r:add("egg2", 1)
	return r, now
end

return {
	["훔치기: 자기 것, 두 개, 남이 든 것은 못 든다"] = function()
		local r = setup()
		assert(not r:take(1, "egg") and r:take(2, "egg"))
		assert(not r:take(2, "egg2") and not r:take(3, "egg") and not r:take(3, "none"))
	end,
	["훔치기: 놓치면 주인 것, 반납하면 내 것"] = function()
		local r = setup()
		r:take(2, "egg")
		assert(r:drop(2) == "egg" and r.items.egg.owner == 1 and r:deposit(2) == nil)
		r:take(2, "egg")
		local id, previous = r:deposit(2)
		assert(id == "egg" and previous == 1 and r.items.egg.owner == 2 and r:deposit(2) == nil)
	end,
	["훔치기: 잠금 중에는 못 가져간다"] = function()
		local r, now = setup()
		r:lock(1)
		assert(not r:take(2, "egg"))
		now.t = 30
		assert(r:take(2, "egg"))
	end,
	["훔치기: 주인이 나가면 든 사람의 손도 빈다"] = function()
		local r = setup()
		r:take(2, "egg")
		r:remove(1)
		assert(r.items.egg == nil and r.carrying[2] == nil and r:deposit(2) == nil)
	end,
}
