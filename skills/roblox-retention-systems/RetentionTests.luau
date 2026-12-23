local Retention = require(game.ServerScriptService.Server.Retention)
local DAY = 86400

return {
	["출석: 하루 한 번, 연속이면 다음 보상"] = function()
		local s = {}
		assert(Retention.claimDaily(s, DAY * 10, { 10, 20 }) == 10)
		assert(Retention.claimDaily(s, DAY * 10 + 100, { 10, 20 }) == nil)
		assert(Retention.claimDaily(s, DAY * 11, { 10, 20 }) == 20)
		assert(Retention.claimDaily(s, DAY * 12, { 10, 20 }) == 10 and s.streak == 3)
	end,
	["출석: 건너뛰면 1일차, 시계가 뒤로 가면 거부"] = function()
		local s = { day = 10, streak = 5 }
		assert(Retention.claimDaily(s, DAY * 9, { 1, 2 }) == nil)
		assert(Retention.claimDaily(s, DAY * 12, { 1, 2 }) == 1 and s.streak == 1)
	end,
	["오프라인: 상한과 음수를 자른다"] = function()
		assert(Retention.offline(nil, 100, 2, 50) == 0)
		assert(Retention.offline(100, 130, 2, 50) == 60)
		assert(Retention.offline(100, 10000, 2, 50) == 100)
		assert(Retention.offline(200, 100, 2, 50) == 0)
	end,
	["강화: 비용, 성공, 실패, 파괴"] = function()
		local rules = { { success = 1, cost = 5 }, { success = 0.5, destroy = 0.2, cost = 5 } }
		local s = { level = 0, coins = 100 }
		assert(Retention.enhance(s, rules, 0.99) == "success" and s.level == 1 and s.coins == 95)
		assert(Retention.enhance(s, rules, 0.9) == "fail" and s.level == 1)
		assert(Retention.enhance(s, rules, 0.6) == "destroy" and s.level == 0)
		assert(Retention.enhance({ level = 0, coins = 1 }, rules, 0) == nil)
		assert(Retention.enhance({ level = 2, coins = 99 }, rules, 0) == nil)
	end,
}
