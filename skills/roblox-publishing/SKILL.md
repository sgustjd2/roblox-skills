---
name: roblox-publishing
description: "로블록스 출시 운영: 게임 업로드/게시, 게임 설정, 그룹·협업(Team Create), 아이콘·썸네일, 광고/홍보, 저작권, 연령 등급, 확률 공개. publish, Creator Hub, maturity questionnaire, Ads Manager, DevEx"
---
# 출시·운영

## 언제 쓰나
게시/업데이트, 대시보드 설정, 협업 권한, 홍보, 저작권·정책 점검. 빌드·자동 게시·서버 재시작·되돌리기·출시 점검표는 `roblox-deploy`. 게임패스·개발자상품 코드는 `roblox-monetization`, 플레이스 간 이동은 `roblox-story-horror`, 음원 재생은 `roblox-atmosphere-audio`.

**정책·요금은 자주 바뀐다.** 아래는 2026-12-22 공식 문서 기준. 실행 전 해당 링크를 다시 확인한다. 게시·공개 전환·광고 결제·수수료 납부는 되돌리기 어렵거나 돈이 드므로 **사용자 승인 후 사용자가 직접** 한다.

## 작업 순서

### 1. 게시/업데이트 (Studio)
- 처음: `File > Publish`(Alt+P) → 이름, 설명, 장르, 기기, 아이콘/썸네일 → 저장. 이후 같은 명령이 업데이트.
- 소유자(Creator)는 처음 게시할 때 **나 / 그룹**을 고른다. 공동 작업·수익 배분 예정이면 처음부터 그룹.
- 플레이스 추가: `File > Publish As > 게임 선택 > Add as a new place`. `Publish`는 지금 편집 중인 플레이스를 덮어쓴다.
- 예시 프로젝트는 Rojo: `rojo build` 결과를 열거나 `rojo serve`로 동기화한 뒤 게시. Studio에서만 만든 객체는 Git에 없으므로 따로 보존한다.

### 2. Creator Hub 설정
- 기본: 이름(50자)·설명(1000자), 장르(3개월에 1회만 변경 — 영상 화면 문구), 부적절 판정 단어는 `#` 처리될 수 있다.
- 공개 범위: `Publish settings > Manage Audience > Manage access` (Playtest / Public 탭). 테스트 중에는 비공개.
- 기기: 데스크톱/모바일/태블릿/VR/콘솔. 최적화·조작 지원 안 한 기기는 끈다.
- 서버: 최대 인원(플레이스 Access), 소셜 슬롯 방식.
- 유료 입장, 비공개 서버(무료/유료).
- API 서비스: Studio에서 DataStore 테스트 시 "Studio Access to API Services" 켜기.
- 로컬라이제이션(자동 번역), 소셜 링크, 업데이트 알림.
- 버전 기록: 플레이스 > Version History에서 이전 버전 복원.

### 3. 아이콘·썸네일
- 아이콘 정사각형 512x512, 썸네일 16:9 1920x1080. 홈 노출용과 체험 상세용 썸네일이 분리되어 있고 상세 페이지용(동영상 포함)은 공개 후 설정(영상 화면 기준).
- 실제 게임 화면과 다른 과장 이미지, 로벅스 지급을 암시하는 이미지는 쓰지 않는다.

### 4. 연령 등급·공개 자격 (공식)
1. `Audience > Content Ratings` 설문을 **정직하게** 작성(공포·폭력·피·확률형 아이템 등). 첫 질문(연령 제한 콘텐츠)에 "아니오"만 답하면 "Content May Vary"로 16+ 연령확인 사용자에게만 공개.
2. 16+ 및 Trusted Friends 공개: 계정 정상·생성 2일 이상, 연령 확인(얼굴 추정 또는 신분증), 설문 첫 질문 답변. 신규 게임 첫 공개는 하루 5개까지.
3. 전체 연령(Kids 5~8 / Select 9~15): 위 + 계정 인증(18+는 신분증), 2단계 인증, Roblox Plus/Premium 2개월 연속 **또는** 게임당 1,000 Robux 환불형 수수료, 전체 설문 후 Minimal/Mild/Moderate, 평가 통과(60일 내 참여도 높은 플레이 100건).
   - 게시 수수료는 게임이 참여도 높은 플레이어 25명을 60일 유지하면 환불된다고 안내한다. 같은 사이트의 FAQ는 자격 취득 90일 뒤(미취득이면 납부 90일 뒤) 자동 환불이라고 적어 **문서가 서로 다르다**. 영구 제재를 받으면 환불 없음.
   - 100건을 채우기 전에 급히 열어야 하면 **신속 심사 50,000 Robux**(환불형, 90일 뒤 조건부 신청)가 있다. 보통은 16+ 공개로 100건을 먼저 모은다. "참여도 높은"은 계정 기간·플레이 시간·최근 60일 Roblox 결제 여부 등으로 판정한다.
- 예시 프로젝트의 공포·스릴러 시나리오는 Kids/Select 노출 여부를 등급 결과로 확인한다.

### 5. 협업
- 개인 게임: Studio 상단 `Collaborate` → 사용자 검색 → Edit/Play → Save. Edit은 친구에게만.
- 그룹 게임: Creator Hub에서 그룹 계정 전환 → Roles → Edit experiences 권한. 개인 추가는 Play만.
- Team Create는 연령 확인 필요, 기본적으로 비슷한 연령대끼리만.
- 동시 스크립트 편집 충돌은 `File > Experience Settings`의 Drafts Mode(Commit, Compare/Merge). Rojo로 관리하는 스크립트는 Git으로 합치고 Studio에서 직접 고치지 않는다 (보강).
- 그룹 페이지에 게임이 안 보이면 그룹 설정의 게임 표시 옵션 확인. 그룹 게임 수익은 그룹 펀드로 들어간다.
- 권한은 최소로, 모르는 사람에게 Edit을 주지 않는다. 외부 협업자 모집 시 급여·권리·수익 배분을 문서로 남긴다 (보강).

### 6. 모델/에셋 업로드
모델 선택 → 우클릭 `Save to Roblox` → 이름·설명·소유자. 툴박스 공개(Distribute on Creator Store)는 필요할 때만. 복사 허용은 재사용 권한을 모두에게 주는 것. 썸네일 각도는 카메라를 복제해 `ThumbnailCamera`(대소문자 일치)로 이름 붙여 모델 안에 넣는다. 올리기 전 비밀 키·관리자 ID가 든 스크립트를 뺀다.

### 7. 홍보
- **Ads Manager**(Creator Hub): 13세+·이메일 인증. 18세 미만·그룹 계정은 광고 크레딧으로만 결제, 카드 등록은 18+. 로벅스→크레딧 전환은 취소 불가. 목표(전체 플레이 / 긴 플레이 베타 / 수익 / Kids·Select)는 게시 후 변경 불가. 심사 약 24시간.
- 소액 Lifetime 예산으로 시험 → 플레이·유지율 확인 후 증액. 영상의 금액·유입 수치는 개인 경험이며 보장이 아니다.
- 그 밖: 아이콘·썸네일 개선, 업데이트 알림, 소셜 링크, 플레이 영상(YouTube), 공모전 참가(주제 적합성 + 실제 체험 요소).

### 8. 수익 구조 개요
패스(1회), 개발자 상품(반복), 구독, 비공개 서버, 유료 입장, Creator Rewards(구 Premium Payouts, 영상 설명), 아바타 아이템 커미션, 몰입형 광고. 판매 수익은 대략 70%가 개발자 몫.
- DevEx: 획득 로벅스 30,000 이상, 표준 1 Robux = $0.0038(2025-09-05 이전 획득분 $0.0035), 이메일 인증·DevEx 포털·세금 서류(W-8/W-9), 13세 이상. 연령 확인된 미국 18+ 사용자의 일부 구매분은 $0.0054. 구매한 로벅스는 대상 아님.
- 몰입형 광고 게재: 18+ 본인 인증·2단계 인증·공개 게임 등 자격 필요(세부 최신 조건은 문서 확인). 광고판은 8x4.5~32x18 스터드, 같은 면에 다른 AdGui/SurfaceGui 금지(영상 화면의 당시 문서).

### 9. 저작권·법·정책
- 자산은 직접 제작, Roblox 제공, 상업적 이용 권리가 확인된 것만. 상업 음원은 삭제 조치 대상이며 계정 제재 가능. Roblox 제공 음원도 Roblox 밖 사용 조건은 별도.
- 타인의 게임·IP(도어즈, 브랜드 광고 패러디 등) 복제 금지. 역사 자료 원문·이미지는 상업 이용 권리를 먼저 확인.
- **확률형 아이템**(로벅스 또는 로벅스로 산 재화): 구매 전 모든 결과와 확률(%) 표시, 합 100%. 키·티켓 간접 구매, 확률 부스트, 천장, 유료 상점 새로고침 포함. 서버에서 `PolicyService:GetPolicyInfoForPlayerAsync()`(pcall)의 `ArePaidRandomItemsRestricted`면 숨김/차단, 거래는 `IsPaidItemTradingAllowed` 확인. 국내는 게임산업법상 확률 표시 의무(2024-03-22 시행)도 있다.
- 로벅스·게임머니의 현금 거래(환전) 금지. 영상은 아이템 거래 자체가 국내법(게임산업법 32조)상 금지라고 설명하나 **해석 미확인** — 거래 기능은 법률 확인 후.
- 좋아요/즐겨찾기 대가 보상, "무료 로벅스" 낚시 문구·게임 금지. 채널의 로벅스 나눔 이벤트 방식은 게임 안에 가져오지 않는다.

## 코드 패턴
유료 뽑기 제한 확인 — `src/server` Script/Module
```lua
local PolicyService = game:GetService("PolicyService")

local function canSellRandom(player: Player): boolean
	local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
	return ok and not info.ArePaidRandomItemsRestricted -- 실패하면 판매 안 함
end
```
구매 처리(`ProcessReceipt`, DataStore pcall, 서버 지급)는 `roblox-monetization`에서.

## 함정·자주 나는 오류
- `Publish As`에서 다른 게임/플레이스를 골라 덮어씀 → Version History로 복원.
- 게시했는데 남이 못 들어옴: 공개 설정, 연령 확인, 설문, 기기 제한 순으로 확인.
- 음원/이미지가 다른 계정·그룹 게임에서 안 나옴: 에셋 소유자와 권한.
- 그룹 게임인데 패스·에셋을 개인 소유로 만들어 수익·권한이 갈림 (보강).
- 업데이트 게시만으로는 켜져 있는 서버가 새 버전이 아니다. 서버 재시작 필요 (보강).

## 영상 방식과 현재 방식 차이
| 영상 방식 | 현재 방식 |
|---|---|
| "공개" 체크만 하면 누구나 입장 | 연령 확인 + 설문 + (전체 연령) 평가·수수료/구독 |
| 웹사이트 "만들기" 탭, 게임 구성 페이지 | Creator Hub(create.roblox.com/dashboard) |
| 사용자 광고(이미지 배너, 로벅스 입찰, 2020) | 폐지·대체됨 → Ads Manager 스폰서 광고 |
| Game Settings의 Collaborate 목록 | 상단 `Collaborate` 버튼 / 그룹 Roles |
| Premium Payouts | Creator Rewards |
| 음원 업로드 로벅스 과금(2021) | 월 무료 업로드 한도제 |
| Genre "All" 드롭다운 | 장르·하위 장르 선택 |

## 검증
- Studio Play가 아니라 **게시 후 실제 클라이언트**에서: 다른(테스트) 계정 입장, 모바일 1대, DataStore 저장, 텔레포트, 음원 재생, 구매(테스트 상품).
- 비공개 상태에서 비허용 계정은 입장 불가인지.
- Publish Settings의 자격 상태·등급 라벨이 의도와 같은지.
- 확률 표시 합계 100%, 제한 사용자에게 뽑기 숨김.

## 출처 (✔ = 화면 확인)
- ✔ 업로드+광고+수익(2026) https://youtu.be/Zx1QY2I0Xgg
- ✔ 업로드 https://youtu.be/PMJUYAoQ2GQ
- ✔ 그룹 게임 업로드 https://youtu.be/MsqsruGPGiQ
- ✔ 모델 툴박스 업로드 https://youtu.be/hT6yBgnHO-4
- ✔ 몰입형 광고 https://youtu.be/ezOEpmSB7GQ
- ✔ 게임 광고(구 방식) https://youtu.be/Vhh_BqASP_E
- ✔ 사운드 저작권 https://youtu.be/EVJPKS8OCWU
- ✔ 저작권·규제 https://youtu.be/fwzDpV7KkgE
- 업로드(구) https://youtu.be/T4lPvTgJRx0 , 점프맵 업로드 부분 https://youtu.be/_UQb31vQqJ0
- 광고판 업데이트 https://youtu.be/1m9jar3BDGs , 수익 방법 https://youtu.be/omYPk_dKVRo , https://youtu.be/aqK9xpJSCnQ , 공모전 https://youtu.be/IsbjTLLmSow

공식(2026-12-22 확인)
- https://create.roblox.com/docs/production/publishing/publish-experiences-and-places
- https://create.roblox.com/docs/production/publishing/kids-and-select
- https://create.roblox.com/docs/projects/collaboration
- https://create.roblox.com/docs/production/promotion/ads-manager
- https://create.roblox.com/docs/production/monetization/paid-random-items
- https://create.roblox.com/docs/production/monetization/developer-exchange (검색 요약으로 확인)
- https://create.roblox.com/docs/production/monetization/immersive-ads (검색 요약으로 확인)
