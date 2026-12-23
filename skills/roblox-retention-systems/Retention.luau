-- 재방문 장치의 판정만 담은 모듈. 서버에서만 쓰고, 시간과 난수는 밖에서 받는다.
local Retention = {}

local DAY = 86400

-- 출석: UTC 날짜가 바뀌면 한 번. 하루를 건너뛰면 1일차부터.
-- state = { day = 마지막으로 받은 날 번호, streak = 연속 일수 }
function Retention.claimDaily(state, now, rewards)
	local today = now // DAY
	if state.day and today <= state.day then return nil end
	state.streak = if state.day == today - 1 then (state.streak or 0) + 1 else 1
	state.day = today
	return rewards[(state.streak - 1) % #rewards + 1], state.streak
end

-- 오프라인 보상: 마지막 저장 시각부터, 상한 시간까지만.
function Retention.offline(lastSeen, now, perSecond, capSeconds)
	if not lastSeen then return 0 end
	return math.floor(math.clamp(now - lastSeen, 0, capSeconds) * perSecond)
end

-- 강화 한 번. level은 0부터. table[level+1] = { success = 0~1, destroy = 0~1, cost = 수 }
-- roll은 [0,1) 난수. 결과: "success" | "fail" | "destroy" | nil(불가)
function Retention.enhance(state, table_, roll)
	local rule = table_[state.level + 1]
	if not rule or state.coins < rule.cost then return nil end
	state.coins -= rule.cost
	if roll < rule.success then
		state.level += 1
		return "success"
	elseif roll < rule.success + (rule.destroy or 0) then
		state.level = 0
		return "destroy"
	end
	return "fail"
end

return Retention
