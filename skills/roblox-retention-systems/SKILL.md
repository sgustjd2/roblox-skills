---
name: roblox-retention-systems
description: "다시 들어올 이유 만들기: 출석 보상, 오프라인 보상, 친구 초대, 강화 성공·실패·파괴, D1·D7 리텐션, 다음 목표. daily reward, offline earnings, invite prompt, PromptGameInvite, enhance, upgrade, streak, retention"
---
# 재방문 장치

## 언제 쓰나
D1·D7이 낮거나, 성장형(인크리멘탈·타이쿤·RPG)에 장기 목표를 넣을 때. 지표 읽기는 `roblox-growth-analytics`, 저장은 `roblox-data-progression`.

핵심 루프가 재미없으면 보상으로 메워지지 않는다. 첫 플레이 이탈부터 고친다. 이야기가 끝나는 게임(예시 프로젝트의 방탈출)에는 출석·강화를 넣지 않는다. 새 사건 추가가 재방문 이유다.

## 고르는 순서
| 장치 | 효과 | 주의 |
|---|---|---|
| 다음 목표 표시 | 지금 할 일이 보임 | 가장 먼저. 코드가 거의 없다 |
| 오프라인 보상 | 접속하자마자 강화할 수 있음 | 상한(2~8시간)을 둔다. 없으면 플레이할 이유가 준다 |
| 출석 보상 | 내일 받을 것을 오늘 보여줌 | 처음 며칠은 바로 쓸 수 있는 것 |
| 친구 초대 | 함께 한 날은 추천 신호 | 초대 안 해도 막히는 것이 없게 |
| 강화 성공·실패 | "한 번만 더" | 아래 정책 확인 |

## 코드
[Retention.luau](Retention.luau)를 `src/server/`로, [RetentionTests.luau](RetentionTests.luau)를 `tests/`로 옮기고 `tests/RunTests.luau`에 등록한다. 날짜·보상 계산은 서버 시간(`os.time()`)만 쓴다.

```lua
-- 접속 시: PlayerData를 읽은 뒤
local data = PlayerData.get(player)
data.daily = data.daily or {}
local coins = Retention.offline(data.lastSeen, os.time(), data.income or 0, 4 * 3600)
if coins > 0 then PlayerData.add(player, "coins", coins) end

-- '받기' 버튼 RemoteEvent
local reward = Retention.claimDaily(data.daily, os.time(), { 100, 150, 250, 300, 400, 500, 1000 })
if reward then PlayerData.add(player, "coins", reward) end

-- 나갈 때: 저장 전에
data.lastSeen = os.time()
```
`PlayerData`는 `roblox-data-progression`의 모듈이다. 읽기에 실패한 상태에서는 지급하지 않는다(`PlayerData.isLoaded`). 강화 난수는 서버의 `Random.new():NextNumber()`를 넘긴다.

### 친구 초대 (클라이언트)
```lua
local SocialService = game:GetService("SocialService")
local player = game:GetService("Players").LocalPlayer

local ok, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
if ok and can then SocialService:PromptGameInvite(player) end
```
버튼을 눌렀을 때만 연다. 초대한 친구 확인·보상은 `player:GetJoinData()`와 공식 [Friend Invite Reward System](https://create.roblox.com/docs/production/promotion/referral-system)을 본다.

## 강화와 정책
- 로벅스, 또는 **로벅스로 살 수 있는 재화**로 강화하면 확률형 아이템이다. 구매 전 성공·실패·파괴 확률 표시(합 100%), `PolicyService` 제한 사용자 차단이 필요하다(`roblox-publishing`). 국내 확률 표시 의무도 있다.
- 플레이로만 번 재화라면 위 의무의 대상인지 달라질 수 있다. **법률 해석 미확인.** 어느 쪽이든 확률은 보여 준다.
- 파괴(0으로)는 어린 플레이어가 크게 이탈하는 지점이다. 파괴 방지 아이템을 유료로 파는 것은 손실 공포를 파는 것이라 권하지 않는다.

## 측정
출석 수령, 오프라인 수령, 강화 시도를 퍼널·커스텀 이벤트로 남기고 넣기 전후의 D1/D7을 비교한다. 한 번에 하나만 넣는다.

## 함정
- 클라이언트 시계로 날짜를 계산한다.
- 상한 없는 오프라인 보상.
- 저장 실패 상태에서 지급해 다음 접속에 또 받는다.
- 보상 팝업 여러 개가 첫 화면을 덮는다.

## 검증
`Retention` 테스트 통과 → Play에서 `lastSeen`을 과거로 바꿔 지급 확인 → 저장 후 재접속해 두 번 받아지지 않는지. 초대창은 Studio가 아니라 게시한 게임에서 확인한다.

## 출처 (확인일 2026-12-23)
- 공식: [Player invite prompts](https://create.roblox.com/docs/production/promotion/invite-prompts) · [Discovery](https://create.roblox.com/docs/discovery) · [Retention](https://create.roblox.com/docs/production/analytics/retention) · [Paid random items](https://create.roblox.com/docs/production/monetization/paid-random-items)
- 제작자 경험담(검증 안 됨): 이승호 [@hvn_studio Threads](https://www.threads.com/@hvn_studio) 2026-11-28 게시물
