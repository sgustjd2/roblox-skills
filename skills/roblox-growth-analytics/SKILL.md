---
name: roblox-growth-analytics
description: "로블록스 게임 성장·분석: 플레이어가 안 옴, 리텐션 D1/D7/D30, 세션 시간, 추천 알고리즘, 검색 노출, 썸네일 클릭률, 퍼널, 광고 실험, A/B 테스트. retention, AnalyticsService, funnel, Home Recommendations, PTR, CTR, CPP, Experiments"
---
# 성장 분석

## 언제 쓰나
출시했는데 유입·재방문이 적을 때, 어떤 업데이트를 먼저 할지 정할 때, 광고·썸네일을 시험할 때, 이탈 지점을 측정할 때.
- 게시·연령 등급·광고 계정/결제 규칙: `roblox-publishing`. 상품·가격·결제 코드: `roblox-monetization`. 썸네일 제작: `roblox-gfx-thumbnail`. 보상 저장: `roblox-data-progression`.
- 광고 집행, 공개 설정, 실험 시작은 돈이나 라이브 게임에 영향을 주므로 사용자 승인 후 사용자가 실행한다.

## 추천이 정해지는 방식 (공식, 2026-12-22)
홈 `Recommended for You`는 **후보 선정 → 개인별 순위** 두 단계다. 순위에는 **그 추천 칸에서 들어온 유저의 행동만** 쓴다.

| 우선 | 신호 | 낮을 때 먼저 볼 곳 |
|---|---|---|
| 최상 | Play through rate(노출 대비 플레이) | 썸네일·제목이 실제 게임과 맞고 알아보기 쉬운가 |
| 최상 | First play bounce(60초 이하 / 61~180초 이탈, 낮을수록 좋음) | 로딩, 첫 화면, 첫 행동까지 걸린 시간 |
| 최상 | 유저당 플레이 일수·플레이 시간(D1 / D2~7 / D8~28) | 핵심 루프, 진행, 새 콘텐츠 |
| 중요 | 친구와 의도적 동시 플레이, 유효 세션, 지출 일수·금액 | 협동 구조 → 그 다음 상품 |

- 유저당 평균이라 작은 게임이 불리하지 않다. 플레이 시간은 유저·게임·일당 60분까지만 센다.
- 초반 성적이 나빠도 영구 불이익은 없다. 이동 구간으로 계속 다시 시험한다. 신규 게임도 28일을 기다리지 않는다.
- 이야기형처럼 끝이 있는 게임이 장르 때문에 감점되지는 않는다.
- 커스텀 썸네일이 없으면 홈 추천 대상이 아니다. 보상 미끼 제목, 내용과 다른 이미지, 남의 게임과 거의 같은 제목·플레이스는 노출이 준다.
- 비교 기준(benchmark)은 참고용이며 순위에 영향이 없다.

## 작업 순서

### 1. 측정부터 넣는다 (출시 전)
첫 접속부터 첫 재미까지 5~8단계를 적고 온보딩 퍼널로 기록한다. 아래 코드 패턴 참고. **게시된 게임의 서버에서만** 전송되므로 Studio에서는 로그로 확인한다.

### 2. 가장 나쁜 지표 하나를 고른다
Creator Hub `게임 > Analytics`: Overview(비슷한 게임 대비 백분위) → Acquisition > Home Recommendations → Engagement(신규 유저 첫 세션 잔존 곡선) → Retention → Funnels.
- 첫 단계(노출→플레이→3분 잔존)가 나쁘면 뒤 지표는 나중에 본다.
- 잔존 곡선이 꺾이는 시각(예: 2분 30초)을 찾고, 새 계정으로 타이머를 켜고 직접 플레이해 그 순간에 무슨 일이 있는지 본다.

| 증상 | 점검·개선 |
|---|---|
| 평균 세션 짧음 | 5분 안에 첫 재미, 짧은 목표가 이어지는가, 행동마다 소리·시각 반응, 썸네일과 내용 불일치 |
| D1 낮음 | 튜토리얼 이탈 단계, 설명 대신 직접 해 보게 하기, 다음에 할 일 예고, 저사양 로딩·오류 |
| D7 낮음 | 진행 속도(너무 빠름/느림), 단·중·장기 목표, 콘텐츠 다양성, 친구와 할 이유 |
| D30 낮음 | 끝낸 뒤 할 것, 작은 업데이트 2~4주·큰 업데이트 2~3개월 주기, 순위·협동 |
| 클릭률 낮음 | 썸네일 2~5장 동시 활성화(개인화), 작은 화면에서 읽히는지 |

D7/D30 그래프는 첫 플레이 날짜 기준이라 최근 날짜가 비어 있는 것이 정상이다. 유입이 갑자기 늘면 리텐션이 일시적으로 내려가는 것도 흔하다.

### 3. 근거 셋을 모아 가설 하나로
정량(퍼널·곡선) + 정성(플레이 관찰, 피드백, 버그 제보) + 같은 장르 상위 게임 비교. 형식:
`[무엇]을 [추가/제거/개선]하면 [지표]가 좋아진다. 이유: [근거 2개 이상]. 되돌릴 기준: [수치·기간]`
한 번에 한 가지만 바꾸고 날짜를 적는다. 나빠지면 되돌린다. 경쟁작은 구조만 참고하고 이름·그림·맵은 복제하지 않는다.

### 4. 비교 방법 고르기
- DAU 1,000 미만: A/B 결과가 유의미하기 어렵다. 전후 코호트 비교 + 직접 관찰.
- 그 이상: Creator Hub `Experiments`. 값은 `Configs`로 빼고(`ConfigService:GetConfigForPlayerAsync(player):GetValue(key)`, 서버, pcall + 기본값), 50/50 두 그룹, 14~60일. 최소 감지 효과(MDE)가 지나치게 크면 하지 않는다. 기간 중 다른 업데이트를 섞지 말고 중간 수치로 결론 내지 않는다.

### 5. 광고는 "시험 유입"으로 쓴다
- 광고 유입의 행동은 홈 추천 순위 신호에서 **제외**된다. 광고가 순위를 직접 올리지도, 깎지도 않는다. 다만 소량의 플레이라도 있으면 후보 선정에 들어가는 데 도움이 된다.
- 쓸모: 신규 유저 표본으로 퍼널·버그 확인, 썸네일 비교(캠페인당 최대 25장).
- 순서: 상한 금액 승인 → 썸네일 2~3장 → 처음 24시간(`Learning`)은 치명적 오류가 아니면 설정 유지 → 이후 클릭률 낮은 이미지 교체, 버그 수정 → 잔존이 나쁘면 광고를 멈추고 게임부터 고친다. 보고 데이터는 최대 48시간 늦다.
- 한 유튜버의 기준(보장 아님): 하루 $10 × 10일, CTR 2.5% 이상, 플레이당 $0.008 이하.
- 지표가 준비될 때까지 홈 추천을 끄려면 `Audience > Advanced Settings > Recommendations > Exclude from recommendations`. 끄지 않으면 추천 유입이 계속 0이므로 **해제 날짜를 일정에 적는다**.
- 외부 홍보는 채널마다 Share Link를 따로 만들어 플레이·D7을 비교한다.

한 제작자의 광고 중단 기준(이승호, Threads 2026-12-06, 검증 안 됨, 장르마다 다름): 플레이 전환율 1% 미만 → 썸네일·제목, 첫 30분 이탈 70% 이상 → 초반 구조, D1 10% 미만 → 재방문 이유(`roblox-retention-systems`). 셋 중 하나면 충분한 표본을 본 뒤 광고를 멈추고 고친다. 같은 제작자는 첫 시험 광고에 $20 이상 쓸 필요가 없다고 말한다.

### 6. 검색에 안 나올 때
1. 공개 상태, 연령·지역 제한, Creator Dashboard의 노출 제한 배너부터 확인.
2. 제목: 고유하고 짧게, 자주 바꾸지 않는다. 낱말 반복 금지. 이모지는 1~2개까지 무방하고 글자 중간에 끼우지 않는다.
3. 설명 첫 문장에 장르와 하는 일을 쓴다. 관련 없는 키워드, 인기 게임 설명 복제 금지.
4. 새 게임은 색인·인기 신호가 쌓일 때까지 밀릴 수 있다(시간은 공식 수치 **미확인**).
5. 정확한 제목으로도 안 나오면 직접 링크 접속이 되는지 확인 후 지원팀에 Universe ID로 문의.

"계속하기(Continue)"에 안 뜨는 문제: 충분히 플레이한 뒤 몇 시간~며칠 기다려 본다. 영상의 "신규 게임 검토 시간" 설명은 제작자 추측이며 공식 근거 **미확인**.

## 코드 패턴
서버 ModuleScript — `src/server/Analytics.luau`
```lua
local AnalyticsService = game:GetService("AnalyticsService")
local RunService = game:GetService("RunService")

local STEPS = { "Joined", "FirstClue", "Puzzle1", "Puzzle2", "Puzzle3" }
local Analytics = {}

local function send(label: string, fn: () -> ())
	if RunService:IsStudio() then
		print("[Analytics]", label) -- Studio에서는 전송되지 않는다
		return
	end
	local ok, err = pcall(fn)
	if not ok then warn("[Analytics]", label, err) end -- 분석 실패로 게임을 멈추지 않는다
end

-- 서버가 직접 판정한 순간에만 호출한다. 클라이언트가 보낸 단계 번호를 그대로 넘기지 않는다.
function Analytics.onboarding(player: Player, step: number)
	local name = STEPS[step]
	if not name then return end
	send(`onboarding {step} {name} {player.UserId}`, function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name)
	end)
end

function Analytics.custom(player: Player, event: string, value: number?, detail: string?)
	send(`{event} {value or 1} {detail or ""}`, function()
		AnalyticsService:LogCustomEvent(player, event, value or 1, {
			[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = detail or "none",
		})
	end)
end

return Analytics
```
- 같은 단계를 여러 번 보내면 처음만 센다. 뒤 단계를 보내면 앞 단계는 자동 완료 처리되므로 **번호 순서를 틀리면 이탈이 숨는다**.
- 상점처럼 반복되는 흐름은 `LogFunnelStepEvent(player, "Shop", sessionId, step, name)`에 `HttpService:GenerateGUID(false)`를 세션마다 하나 쓴다.
- 이벤트 이름을 늘리지 말고 커스텀 필드(최대 3개, 문자열)로 나눈다. 한도: 커스텀 이벤트 100개, 퍼널 10개(각 100단계), 분당 120 + 20×동시접속 요청. 반영은 최대 24시간.
- 이름·채팅·나이 등 개인정보를 필드에 넣지 않는다(보강).

## 함정
- 평균만 보고 판단: 신규/복귀, 기기, 유입 경로로 나눠 본다. 광고 유입이 섞이면 전체 평균이 달라진다.
- 영상의 D1 15%, 세션 10~15분을 절대 기준으로 쓰지 않는다. 같은 영상 화면의 스포츠·레이싱 기준은 D1 중앙값 6.95%, 90번째 백분위 12%였다. 내 게임 Overview의 백분위를 쓴다.
- 업데이트 다음 날 노출이 안 는다고 되돌리기: 요일·방학·경쟁작 영향이 있으니 같은 요일끼리, 최소 7일 단위로 본다.
- 떠나면 손해라고 압박하거나 과장 보상·미끼 썸네일로 수치를 올리지 않는다. 이탈률과 정책 양쪽에서 손해다.
- 외부 분석 사이트의 "기회 점수"는 해당 서비스의 추정치다. 가입·결제 없이 공식 지표로 먼저 판단한다.

## 영상 방식과 현재 방식 차이
| 영상 | 현재(공식) |
|---|---|
| "나쁜 게임에 광고하면 알고리즘에 나쁜 데이터를 준다" / "광고로 데이터를 먹여야 밀어준다" | 광고 유입 행동은 순위 신호에서 제외, 불이익 없음 |
| "알고리즘이 최종 판정을 내리면 끝" | 매일 다시 시험, 영구 감점 없음 |
| 신호 = 세션·리텐션·수익 셋 | PTR, 첫 플레이 이탈, 플레이 일수·시간이 최상위(수익은 그 다음) |
| Beta mode 토글 | 영상 화면 설명은 "홈 추천에 안 나온다". 현재 문서에는 Exclude from recommendations로 안내(이름만 바뀐 것인지는 **미확인**) |
| 제목 이모지는 무조건 불리 | 1~2개는 무방, 과다 사용만 문제 |
| 인기 게임 설명을 따라 쓰기 | 비독창적 메타데이터는 노출 감소 사유 |

## 검증
1. Studio Play: Output에 단계가 1→5 순서로 한 번씩 찍히고, 분석 호출을 일부러 실패시켜도 퍼즐이 진행된다.
2. 게시 후(비공개 시험) 테스트 계정으로 완주 → 24시간 뒤 Funnels에 각 단계 인원이 보인다.
3. 변경 기록에 날짜, 가설, 바꾼 것, 전후 수치, 유지/되돌림이 남아 있다.

## 출처 (✔ = 화면 확인)
- Roblox Creators — What are retention metrics (2023) https://youtu.be/LpAU6TheAZ4
- ✔ Psuedon — How to ACTUALLY grow your Roblox game (2026) https://youtu.be/hetmWWDdQlg
- rasdev — the entire roblox algorithm explained (2026, 자막만) https://youtu.be/s0f09ivhir0
- ✔ Tizzy RBLX — How to Improve Your Roblox Game Stats (2026) https://youtu.be/HFcegpPPvpI
- ✔ MoseyTube77 — Roblox Ads Strategy (2026, 화면은 게임 플레이라 수치는 자막 기준) https://youtu.be/d9UxSCiz3us
- Yellot — 게임이 검색되지 않는 이유 (2023) https://youtu.be/Hl7LW1Uc_NE
- Yellot — 계속 참가하기에 뜨지 않는 이유 (2023) https://youtu.be/FbH5Z4uIkmE

공식(2026-12-22 확인): https://create.roblox.com/docs/discovery · https://create.roblox.com/docs/discovery-faq · https://create.roblox.com/docs/production/analytics/retention (같은 경로의 `engagement`, `acquisition`, `funnel-events`, `custom-events`, `custom-fields`, `event-types`) · https://create.roblox.com/docs/production/experiments · https://create.roblox.com/docs/production/configs · https://create.roblox.com/docs/production/publishing/thumbnails · https://create.roblox.com/docs/production/publishing/publish-games-and-places · https://create.roblox.com/docs/production/promotion/ads-manager · https://create.roblox.com/docs/production/promotion/share-links
