# 퍼즐 종류별 코드

모두 `src/server/PuzzleService.luau`에 붙이는 조각이다. 별도 표시가 없으면 `handle` 안, `if action == "Submit"` 앞에 넣는다. 코드는 직접 작성했고 Studio 실행은 하지 않았다. 적용할 때 테스트를 함께 추가한다. 예시의 5단계, 6단계는 실제 번호로 바꾼다.

## 순서 장치 (레버, 플라스크, 버튼)
비밀 모듈: `levers = { lever_a = true, lever_b = true, lever_c = true }`, `leverOrder = { "lever_b", "lever_a", "lever_c" }`
```lua
if action == "Press" then
	local id = payload.objectId
	if s.step ~= 5 or type(id) ~= "string" or not self.answers.levers[id] then
		return fail("invalid")
	end
	if not self.interactionValidator(key, action, payload, s) then
		return fail("too_far")
	end
	if not s.inputs or #s.inputs >= #self.answers.leverOrder then
		s.inputs = {} -- 다 누른 뒤 또 누르면 처음부터
	end
	table.insert(s.inputs, id)
	return { ok = true, state = self:_snapshot(s) }
end
```
`_check`에서는 `session.inputs`만 본다. 클라이언트가 보낸 배열은 쓰지 않는다.
```lua
elseif step == 5 then
	local order, inputs = self.answers.leverOrder, session.inputs or {}
	if #inputs ~= #order then
		return false
	end
	return true, table.concat(inputs, "|") == table.concat(order, "|")
```
- `_snapshot`에 `inputs = table.clone(s.inputs or {})`를 추가해 내려간 레버를 그린다.
- `Submit`의 오답 분기와 `_advance`에서 `s.inputs = nil`.
- 거리 검사: `Press`면 `objectId`와 같은 Attribute를 가진 프롭, `Submit`이면 확인 장치.
- `MIN_INTERVAL` 0.25초보다 빠른 연타는 `rate_limited`가 된다. 클라이언트는 응답이 올 때까지 다음 입력을 막는다(`submit`의 `busy`).

## 열쇠·키카드
한 판 안에서만 쓰는 열쇠는 Tool이 아니라 세션 값으로 둔다. 떨어뜨리기, 사망 시 분실, 남에게 전달 문제가 없다.

비밀 모듈: `pickups = { key_archive = 5 }`(주울 수 있는 단계), `locks = { archive_door = "key_archive" }`
```lua
if action == "PickUp" then
	local id = payload.itemId
	if type(id) ~= "string" or self.answers.pickups[id] ~= s.step then
		return fail("invalid")
	end
	if not self.interactionValidator(key, action, payload, s) then
		return fail("too_far")
	end
	s.items = s.items or {}
	s.items[id] = true -- 두 번 주워도 하나
	return { ok = true, state = self:_snapshot(s) }
end
```
문 단계의 `_check`:
```lua
elseif step == 6 then
	local needed = type(payload.lockId) == "string" and self.answers.locks[payload.lockId]
	if not needed then
		return false
	end
	return true, session.items ~= nil and session.items[needed] == true
```
- 열쇠 없이 여는 것은 오답이 아니라 안내("잠겨 있다")가 낫다. 그 경우 `_check` 전에 `fail("locked")`로 돌려주고 클라이언트 `submit`에 문구를 추가한다.
- 열쇠 여러 개: 참고 영상은 방마다 3개를 모으면 출구 패널의 불이 하나씩 켜진다. `s.items` 개수로 판정한다.
- `_snapshot`에 `items`를 추가하고, HUD에 소지품 칸을 둔다.
- 손에 드는 키카드가 꼭 필요하면(일반 게임) 서버의 `prompt.Triggered`에서 `character:FindFirstChildOfClass("Tool")`의 Attribute `ItemId`를 확인한다. 이름 비교와 `Touched`는 쓰지 않는다.

## 한글·영문 암호
```lua
local function normalize(text)
	if type(text) ~= "string" or #text > 120 or not utf8.len(text) then
		return nil
	end
	return string.lower((string.gsub(utf8.nfcnormalize(text), "%s+", "")))
end
```
- 띄어쓰기를 무시한다. 한글은 띄어쓰기로 틀리기 쉽고, 입력기에서 마지막 글자가 조합 중이면 빠질 수 있다. `Text`를 매번 읽지 말고 `FocusLost` 뒤에 보낸다.
- `_check`에서 `normalize(payload.text)`가 nil 또는 빈 문자열이면 `return false`, 아니면 정규화한 정답과 비교.
- 플레이어가 쓴 글을 **다른 사람에게 보여 주면** 텍스트 필터가 필요하다. 판정에만 쓰면 화면에 다시 내보내지 않는다.

## 타이머
서버 시계로 재고, 화면은 표시만 한다.
```lua
-- Start에서 세션을 만들 때
local s = { step = 1, hints = {}, journal = {}, unlocks = {}, startedAt = now }
-- _advance 끝에서
if s.step > self.lastStep then s.finishedAt = self.clock() end
-- _snapshot 필드
elapsed = (s.finishedAt or self.clock()) - s.startedAt,
```
클라이언트는 응답을 받을 때 `base = os.clock() - state.elapsed`로 맞추고 0.1초마다 `os.clock() - base`를 그린다. 클라이언트가 보낸 시간은 기록에 쓰지 않는다.
- 기본은 올라가는 시간. 카운트다운 시나리오(야간열차)는 시간이 끝나도 실패시키지 않고, 카운트다운 없는 모드를 함께 둔다(설계 문서).
- 최고 기록 순위는 저장이 필요해 현재 MVP 범위 밖이다. 승인되면 `OrderedDataStore`에 밀리초 정수로 저장하고 오름차순으로 읽는다. pcall·재시도는 `roblox-data-progression`.

## 협동
승인 전에는 만들지 않는다. 서버 구성(파티 하나 = 예약 서버 하나)은 `roblox-round-lobby`를 따른다. 코드에서 바뀌는 곳:
1. `handle(sessionKey, action, payload, actor)`: `self.sessions[sessionKey]`, `self:_guard(actor)`, `self.interactionValidator(actor, ...)`. 지금처럼 `key` 하나로 묶으면 한 사람의 연타와 오답이 모두를 잠근다.
2. 요청이 성공하면 나머지 파티원에게 `RemoteEvent`로 `state`를 보내고, 클라이언트는 같은 `applyState`로 그린다.
3. 집기 상태는 `s.selectedCard` 하나가 아니라 `s.held[actor]`. 같은 카드를 둘이 들 수 없게 하고, 나가면 반납한다.
4. `remove(actor)`는 가드만 지운다. 세션은 마지막 사람이 나갈 때 지운다.
5. 퍼즐은 역할을 나눈다(한 명은 기록 읽기, 한 명은 장치 조작). 동시에 발판을 밟는 퍼즐은 혼자일 때의 대안을 함께 만든다. 단서는 모두의 수첩에 남긴다.

## 두 번째 방
현재 하나로 고정된 곳(2026-12-22 코드 기준):

| 위치 | 고정된 내용 | 바꿀 방향 |
|---|---|---|
| `Main.server` | 비밀 모듈 하나를 `require`, 서비스 하나 | 시나리오 ID → 서비스 표(아래) |
| `Main.server` `canUseWorldObject` | 전역 이름 검색, 단계 번호 분기 | 시나리오별 함수, 검색은 그 방 Model 안에서 |
| `PuzzleService.new` / `_check` / `CollectCard` | `trays`, `bundles`, `cards` 필수, 1·2·3단계 고정 | 단계마다 `kind`를 두고 종류별 판정 표로 분리 |
| `RoomBuilder.build` | `ScenarioRoom` 하나, 절대 좌표 | 방 빌더 파일 분리, 공용 함수(`part`, `sign`, `propLabel`, `interaction`)는 모듈로 |
| `Protocol.PlayableScenarioId`, `CatalogTests` | 플레이 가능 방은 하나 | ID 목록 |
| `Scenario.luau`, `Main.client` | 공개 모듈 하나, 카드 6장, 단계별 분기 | 선택한 시나리오의 공개 모듈과 화면 처리 |

종류별 판정 표 — 두 방이 같은 종류를 쓸 때 만든다:
```lua
local KINDS = {}
function KINDS.code(def, payload)
	local code = payload.code
	if type(code) ~= "string" or not string.match(code, "^%d+$") or #code ~= #def.answer then
		return false
	end
	return true, code == def.answer
end
function KINDS.choice(def, payload)
	local id = payload.choiceId
	if type(id) ~= "string" or not table.find(def.options, id) then
		return false
	end
	return true, id == def.answer
end
-- _check: local def = self.answers.steps[step]; return KINDS[def.kind](def, payload, session)
```

서버 라우팅(`Main.server`). 서비스가 시나리오마다 있으므로 잠금도 방별로 유지된다:
```lua
local services = {} -- [scenarioId] = PuzzleService.new(answers, nil, validator)
local active = {}   -- [player] = scenarioId

remote.OnServerInvoke = function(player, action, payload)
	if action == "Start" and type(payload) == "table" and type(payload.scenarioId) == "string" then
		if not services[payload.scenarioId] then
			return { ok = false, code = "unavailable" }
		end
		active[player] = payload.scenarioId
	end
	local service = services[active[player]]
	if not service then
		return { ok = false, code = "no_session" }
	end
	local ok, result = pcall(service.handle, service, player, action, payload)
	if ok then return result end
	warn("[ScenarioRequest] 처리 오류:", result)
	return { ok = false, code = "server_error" }
end
```
`PlayerRemoving`에서는 모든 서비스의 `remove(player)`와 `active[player] = nil`을 부른다.
`active[player]`가 nil이면 `services[nil]`은 nil을 돌려주므로 안전하다.

방 배치: 방마다 빌드한 뒤 `room:TranslateBy(Vector3.new(200 * index, 0, 0))`로 띄운다. `SpawnLocation`은 하나만 켜고, 시작이 승인되면 서버가 `character:PivotTo(입구)`로 옮긴다. 방이 크거나 많으면 플레이스를 나눈다(`roblox-round-lobby`).

기존 첫 방 테스트가 모두 통과하는 상태에서 일반화를 끝낸 다음 새 방을 넣는다. 두 작업을 한 번에 하지 않는다.
