-- 예시 프로젝트의 tests/ 형식({ [이름] = 함수 }). Receipts를 src/server에 둘 때 함께 옮긴다.
local Receipts = require(game.ServerScriptService.Server.Receipts)

local function setup(overrides)
	local player = { UserId = 1 }
	local env = { player = player, online = true, data = { coins = 0, receipts = {} }, saves = 0, saveOk = true, slept = 0 }
	local deps = {
		products = {
			[10] = function(_, data) data.coins += 100 return true end,
			[11] = function() error("boom") end,
			[12] = function() return false end,
		},
		getPlayer = function() return if env.online then player else nil end,
		getData = function() return env.data end,
		save = function() env.saves += 1 return env.saveOk end,
		sleep = function(s) env.slept += s end,
	}
	for k, v in overrides or {} do deps[k] = v end
	env.process = Receipts.new(deps)
	return env
end
local function receipt(productId, purchaseId)
	return { PlayerId = 1, ProductId = productId, PurchaseId = purchaseId or "p1" }
end

return {
	["영수증: 지급하고 저장되면 완료"] = function()
		local e = setup()
		assert(e.process(receipt(10)) == true and e.data.coins == 100 and e.saves == 1)
	end,
	["영수증: 같은 PurchaseId는 한 번만, 다른 구매는 또 지급"] = function()
		local e = setup()
		assert(e.process(receipt(10)) and e.process(receipt(10)) and e.data.coins == 100)
		assert(e.process(receipt(10, "p2")) and e.data.coins == 200)
	end,
	["영수증: 저장 실패면 미완료, 재전달 때 중복 지급 없이 완료"] = function()
		local e = setup()
		e.saveOk = false
		assert(e.process(receipt(10)) == false and e.saves == 3 and e.data.coins == 100)
		e.saveOk = true
		assert(e.process(receipt(10)) == true and e.data.coins == 100)
	end,
	["영수증: 데이터 로드를 기다렸다 지급"] = function()
		local e = setup()
		local loaded, calls = e.data, 0
		local process = Receipts.new({
			products = { [10] = function(_, data) data.coins += 100 return true end },
			getPlayer = function() return e.player end,
			getData = function() calls += 1 return if calls > 3 then loaded else nil end,
			save = function() return true end,
			sleep = function() end,
		})
		assert(process(receipt(10)) == true and loaded.coins == 100)
	end,
	["영수증: 로드 실패·퇴장·미등록·지급 오류는 모두 미완료"] = function()
		local e = setup({ getData = function() return nil end })
		assert(e.process(receipt(10)) == false and e.slept == 30 and e.saves == 0)
		e = setup()
		e.online = false
		assert(e.process(receipt(10)) == false and e.data.coins == 0)
		e = setup()
		for _, id in { 99, 11, 12 } do
			assert(e.process(receipt(id)) == false)
		end
		assert(next(e.data.receipts) == nil and e.saves == 0)
	end,
	["영수증: 저장 중 같은 영수증이 겹쳐 와도 한 번만 지급"] = function()
		local e
		local reentered = false
		e = setup({ save = function()
			if not reentered then
				reentered = true
				assert(e.process(receipt(10)) == true)
			end
			return true
		end })
		assert(e.process(receipt(10)) == true and e.data.coins == 100)
	end,
}
