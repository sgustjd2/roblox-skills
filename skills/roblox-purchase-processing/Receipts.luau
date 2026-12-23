-- 디벨로퍼 프로덕트 영수증 처리. 서비스는 deps로 받아 테스트할 수 있게 했다.
-- 반환값 true = 지급과 영수증 기록이 함께 저장됨. 이때만 Roblox에 완료로 답한다.
export type Deps = {
	-- [productId] = 지급 함수. 저장되는 데이터만 바꾸고 true를 돌려준다. yield 금지, 바꾸기 전에 검사부터.
	products: { [number]: (player: any, data: any, receipt: any) -> boolean },
	getPlayer: (userId: number) -> any?,
	getData: (player: any) -> any?, -- 로드에 "성공한" 데이터만. 로드 중·실패면 nil. data.receipts 표가 있어야 한다
	save: (player: any) -> boolean,
	sleep: ((seconds: number) -> ())?,
}

local LOAD_WAIT, LOAD_POLL, SAVE_TRIES = 30, 0.5, 3

local Receipts = {}

function Receipts.new(deps: Deps): (receipt: any) -> boolean
	local sleep = deps.sleep or task.wait
	return function(receipt)
		local grant = deps.products[receipt.ProductId]
		if not grant then
			warn("[Receipts] 등록되지 않은 상품:", receipt.ProductId)
			return false
		end

		-- 게임 밖에서 산 상품은 입장 직후, 저장 데이터보다 먼저 올 수 있다
		local player, data
		for _ = 1, LOAD_WAIT / LOAD_POLL do
			player = deps.getPlayer(receipt.PlayerId)
			if not player then return false end
			data = deps.getData(player)
			if data then break end
			sleep(LOAD_POLL)
		end
		if not data then return false end

		if not data.receipts[receipt.PurchaseId] then
			local ok, granted = pcall(grant, player, data, receipt)
			if not ok or granted ~= true then
				warn("[Receipts] 지급 실패:", receipt.ProductId, granted)
				return false
			end
			data.receipts[receipt.PurchaseId] = os.time()
		end

		-- 같은 서버에서는 시간이 지나도 자동 재호출되지 않으므로 저장을 여기서 재시도한다
		for attempt = 1, SAVE_TRIES do
			if deps.save(player) then return true end
			if attempt < SAVE_TRIES then sleep(2 ^ attempt) end
			if deps.getPlayer(receipt.PlayerId) ~= player then return false end
		end
		return false
	end
end

return Receipts
