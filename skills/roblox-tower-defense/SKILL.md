---
name: roblox-tower-defense
description: "로블록스 타워디펜스(타디) 제작 시 사용. 맵, 웨이포인트, 웨이브, 몬스터, 유닛(영웅) 배치, 공격, 업그레이드, 판매, 상점, 뽑기, 클리어 보상, 로비 텔레포트. Tower defense, waypoint, wave spawner, placement, TeleportAsync"
---
# 로블록스 타워디펜스 만들기

## 언제 쓰나
타워디펜스(또는 웨이브 방어) 시스템을 새로 만들거나 고칠 때. UI 세부(비율, 트윈, BillboardGui 꾸미기)는 `roblox-gui-ui` 스킬을 같이 쓴다.
전체 Luau 코드는 [reference.md](reference.md)에 있다.

구조: 로비 Place(대기존, 상점, 뽑기) → 예약 서버 → 게임 Place(맵 1개당 Place 1개).

Rojo 배치(예시 프로젝트 기준): 설정 모듈 `src/shared/` → `ReplicatedStorage.Shared`, 서버 `src/server/`, 클라이언트 `src/client/`. 맵, 모델, GUI는 Rojo 트리에 없으므로 Studio에서 만들고 place 파일에 저장한다. 현재 저장소 게임은 방탈출이므로 타워디펜스는 별도 프로젝트/Place로 분리한다.

## 작업 순서 (앞 단계를 Play로 확인하고 다음으로)

### 1. 로비와 텔레포트
- 파일 > Publish to Roblox 후 Asset Manager(영상 표기 "S 매니저") > Places > Add New Place로 게임 Place를 만들고 우클릭 > Copy ID. 새 Place도 열어서 Publish.
- 대기존 모델: `TouchPart`(입장 감지, 투명), `In`/`Out`(안/밖 이동 위치), SurfaceGui(맵 이미지, 인원 n/4, 남은 시간), 나가기 버튼. 벽, 천장을 막아 이탈 방지.
- 영상 값: 대기 20초(15초 미만 비권장), 최대 4명.
- 맵을 늘릴 때는 대기존 모델을 복제해 Place ID, 이미지, 이름만 바꾼다.

### 2. 게임 맵
- 구성: 몬스터 길, 시작 동굴, 지켜야 할 성, 플레이어 SpawnLocation, 배치 금지 구역.
- `Workspace.Waypoints` 폴더: 길 꺾이는 곳마다 파트 `1, 2, 3 ... n`(마지막 = 성). Anchored, CanCollide/CanTouch/CanQuery 끔, Transparency 1. 긴 직선은 중간에 하나 더(MoveTo 8초 제한).
- `Workspace.NoPlace` 폴더: 길, 성, 동굴, 장식 위를 덮는 투명 Anchored 파트. 웨이포인트보다 높고 넉넉하게.
- `Workspace.Castle`(Model): Attribute `Health = 1000`, `MaxHealth = 1000`.
- 빈 폴더 `Workspace.Mobs`, `Workspace.Towers`.

### 3. 몬스터
- 필수: `Humanoid`, 투명 `HumanoidRootPart`(몸통 크기, PrimaryPart), `Head`, 몸통. 모든 파트 Anchored 해제.
- 커스텀 몹: 데칼을 붙여 Front 면을 먼저 확인(안 하면 옆으로 걷는다). Motor6D로 루트-몸통-머리/팔 연결, 관절점을 어깨/목으로 이동(영상은 RigEdit Lite 플러그인). 사람 파트명(`Torso` 등)을 피하면 Humanoid의 리그 변형을 막는다.
- 리그 몹: Avatar > Rig Builder(R6/R15) 후 옷, 액세서리, 피부색, 얼굴 적용.
- `Humanoid.DisplayDistanceType = None`, 다리 없는 몹은 `HipHeight = 0`.
- 걷기 Animation(Loop 켜고 게시)을 모델에 `Animation`이라는 이름으로 넣는다. 리그 타입(R6/R15)에 맞는 애니메이션만 동작한다.
- 체력바: `Head`에 BillboardGui. Size는 Scale(약 `{3,0},{0.5,0}`), StudsOffset Y 2.5, AlwaysOnTop 켬. 구조는 배경 Frame > 빨강 Frame > 초록 Frame(Scale 1,1) + 이름/HP TextLabel.
- 원본은 `ReplicatedStorage.Mobs`에 보관. 일반/빠른/보스 몹은 수치와 크기만 바꿔 복제.
- 영상 값: WalkSpeed 6, HP 150, 성 피해 10(일반)/50(강)/500(보스).

### 4. 웨이브, 성 체력, HUD
- 웨이브 정의는 설정 모듈의 표로 둔다(영상은 `Waves/1/Blue`(IntValue=5) 폴더 방식). 30~40 웨이브 이하 권장(이탈 방지).
- HUD(ScreenGui `MainGui`): 성 체력바 + `현재/최대`, `Wave n`, 타이머, `나의 유닛 수 n/20`. 크기는 Scale.
- 타이머 계산(영상 방식): (웨이포인트 총 길이 / 그 웨이브의 최저 WalkSpeed) + 몹 수 x 스폰 간격. 3, 1초 남으면 빨간색.
- 다음 웨이브 대기 5초(영상 값). 성 체력 0이면 패배 처리, 웨이브와 남은 몹 정리(보강).

### 5. 충돌 그룹
- `Mobs`끼리, `Mobs`-`Players`, `Players`-`Towers`, `Mobs`-`Towers`는 충돌 끔. 몹의 CanCollide를 끄면 땅 아래로 떨어지므로 CollisionGroup으로 처리한다.

### 6. 유닛(타워)
- Rig Builder R6 + 옷/헬멧/무기(Tool 안 스크립트 전부 삭제, Handle만 남긴다). `DisplayDistanceType = None`.
- 애니메이션 2개: `Idle`(Loop 켬), `Attack`(Loop 끔, 준비동작 최소, Priority Action).
- 총구에 `Attachment` + ParticleEmitter(Enabled 끔, Rate 100).
- `ReplicatedStorage.Units`에 보관. 모델 이름 = 설정 키 = 상점 버튼 이름(불일치가 영상 시청자 최다 오류).
- PrimaryPart = HumanoidRootPart(Anchored), 나머지 파트는 CanCollide를 켠 채 관절 유지.

### 7. 로드아웃, 상점, 뽑기 (로비)
- 하단 슬롯 5개(ImageButton + 이름 + 가격). 슬롯 Frame 이름 `1~5`, 장착 순서를 배열로 저장해 로비와 게임에서 같게 표시.
- 상점: 버튼 → ShopFrame → 유닛 클릭 → 상세(이미지, 설명, 가격, 버튼). 버튼 상태 3가지: BUY / 장착 / 해제. 영상 값: 유닛 가격 300, 장착 최대 5.
- 영구 재화(로비 상점/뽑기)와 매치 재화(배치/업그레이드)를 분리한다. 매치 재화는 저장하지 않는다(보강).
- 뽑기: 서버가 가중치로 결정, 등급(레전더리 등)별 색, 상자 연출은 클라이언트. 상점 구매품은 삭제 불가, 뽑기 유닛만 삭제 버튼.

### 8. 배치 (게임)
- 슬롯 클릭 → 반투명 미리보기 + Highlight + 범위 원 → 가능 흰색 / 불가 빨강 → 클릭(PC) 또는 `TouchTapInWorld`(모바일)로 확정, `Q`로 취소(모바일용 취소 버튼도 추가).
- 최대 유닛 수 20(영상 값). 클라이언트의 색 표시는 미리보기일 뿐이고 판정은 서버가 다시 한다.

### 9. 공격, 코인, 업그레이드, 판매
- 유닛 스탯: `damage, cooldown, range, shotCoin`. 몹 처치 보상은 몹별(영상 값: 30/50/70/보스 500), 발사당 1코인(군인).
- 유닛 모델에 `ClickDetector`(또는 화면 탭 레이캐스트) → 업그레이드 창(이름, 이미지, 레벨, 데미지/쿨타임/범위, 총 데미지, 업그레이드 가격, 판매가, 닫기). 빈 곳 클릭 시 무반응, 다른 유닛을 누르면 이전 범위 원 제거.
- 영상 레벨표(군인, 1~5): 판매 50/100/200/250..., 업그레이드 가격 250/300/500..., 데미지 45→60, 쿨타임 1→0.5, 범위 30~35.
- 레벨업 때 `ServerStorage.Accessories/<유닛>/<레벨>`의 액세서리를 입혀 외형 변화(누적 또는 이전 것 삭제).

### 10. 클리어 보상, 로비 복귀
- 승리 조건: 마지막 웨이브 스폰 완료 + 몹 0 + 성 체력 > 0. 서버가 영구 코인 지급(영상 값 100) 후 결과 창을 띄우고 로비 버튼으로 복귀.

## 코드 패턴
[reference.md](reference.md): 설정 모듈, 충돌 그룹, 웨이브/이동 서버, 배치 검증, 공격 루프, 업그레이드/판매, 뽑기, 로비 텔레포트, 저장.

핵심 규칙:
- 클라이언트는 "무엇을/어디에"만 보낸다. 가격, 스탯, 소유, 위치 유효성은 서버가 판정.
- 스탯 표는 `ReplicatedStorage`의 ModuleScript 하나. 클라이언트도 읽으므로 NumberValue 복사가 필요 없다(판정은 서버 값).
- 유닛마다 Script를 복제하지 말고 서버 루프 하나가 모든 타워를 돌린다(보강).

## 함정, 자주 나는 오류
- 웨이포인트에서 몹이 멈칫: 서버가 네트워크 소유권을 가져야 한다. `mob.PrimaryPart:SetNetworkOwner(nil)`(Workspace에 넣은 뒤, Anchored 파트에는 호출 불가).
- 몹이 길을 벗어남/중간에 섬: MoveTo는 8초 후 포기한다. `MoveToFinished`가 false면 다시 호출.
- 미리보기 유닛이 하늘로 솟음: 마우스 레이가 미리보기 자신을 맞힌다. `RaycastParams`에서 미리보기와 몹을 제외. 하늘을 가리키면 결과 nil이므로 이전 위치 유지.
- 범위 원과 실제 사거리가 다름: `range`는 반지름, 원의 지름 = `range * 2`.
- 영상 방식 원 GUI는 파트 크기(300)로 나눠 Scale을 정한다. Cylinder 파트면 `Size = Vector3.new(0.2, range*2, range*2)` + Z축 90도 회전으로 끝난다(보강).
- 설치는 되는데 저장 안 됨: Game Settings > Security > API Services 켜기, Publish 필요.
- 텔레포트 실패: 두 Place 모두 Publish. `pcall`과 `TeleportInitFailed` 처리.
- **확률 표기 불일치**: 영상 화면의 GUI는 40/35/15/9/1%인데 서버 설정은 50/25/15/9/1이었다. 반드시 서버의 같은 표에서 확률을 계산해 표시한다.
- Robux로 살 수 있는 재화로 뽑기를 하면 유료 랜덤 아이템이다: 구매 전 항목별 수치 확률(합 100%) 공개, `ArePaidRandomItemsRestricted` 확인, 제한 사용자에게 대체 수단.
- 툴박스 모델(영상의 키트 포함)은 넣기 전에 안의 Script를 열어 `require(숫자)`, `getfenv`, `loadstring`, 외부 HTTP가 있는지 확인.

## 영상 방식과 현재 방식 차이
| 영상 방식 | 현재 방식 |
|---|---|
| `wait`, `spawn` | `task.wait`, `task.spawn` |
| `Humanoid:LoadAnimation` / `FindFirstChild("Animator")` | `Animator:LoadAnimation`, 서버에서 Animator 없으면 생성 |
| `TweenSize` | `TweenService:Create` |
| `Player:GetMouse()`, `TargetFilter` | `UserInputService` + `ViewportPointToRay` + `RaycastParams` |
| `Touched`로 대기존 입장/이탈 | `GetPartBoundsInBox` 주기 검사(보강) |
| 비공개 서버 텔레포트(영상은 HTTP 서비스 켜라고 안내) | `TeleportAsync` + `TeleportOptions.ReservedServerId = HttpService:GenerateGUID(false)`(`ShouldReserveServer`는 지원 종료). 같은 경험 내 이동에 HTTP 필요 여부는 공식 문서에 없음(미확인) |
| Studio에서는 텔레포트 오류 | 현재 문서상 Test/Team Test에서 `TeleportAsync` 동작(제한 있음). 최종 확인은 실서버 |
| 클라이언트가 CFrame, 대상 Target 전송 | 위치 Vector3만 받고 서버가 재검사 |
| `HaveUnit` 등 Value 폴더 | 서버 테이블 + Attribute |
| "S 매니저", 게임 설정 메뉴 | Asset Manager, 설정 메뉴 위치는 Studio 버전에 따라 다름(미확인) |

## 검증 (Studio Play, reference.md 코드는 Studio에서 실행 검증 전)
- [ ] 몹이 1→n 순서로 멈춤 없이 이동, 성 도달 시 체력 감소, 서로 통과
- [ ] 웨이브 번호/타이머/성 체력바 갱신, 성 0이면 패배
- [ ] NoPlace 위, 유닛 겹침, 돈 부족, 21번째 설치가 서버에서 거부됨
- [ ] 사거리 원 안의 몹만 공격, 처치 보상 1회만 지급
- [ ] 다른 플레이어 유닛 업그레이드/판매 요청 거부(Start Server & Clients 2명)
- [ ] 마지막 웨이브 후 보상 1회, 재접속 시 코인/유닛 유지
- [ ] 표시 확률 합 100%이고 서버 가중치와 일치
- [ ] Device Emulator에서 탭 배치 가능
- [ ] (게시 후) 로비 → 예약 서버 → 로비 왕복

## 출처
@YellotStudio 타워디펜스 시리즈. ✔ = 화면 캡처 확인.
- #1 텔레포트 ✔ https://youtu.be/_lmtiNMsm9U
- #2 맵 https://youtu.be/7BNY50pWsBU
- #3 커스텀 몬스터 https://youtu.be/E_6wOxYMslo
- #4 체력바 ✔ https://youtu.be/c0noxFChxKg
- #5 웨이포인트 https://youtu.be/UZbp3dBsDRU
- #6 성 체력 ✔ https://youtu.be/tKrGrytUYOQ
- #7 웨이브 GUI https://youtu.be/GO3qsiLIUDQ
- #8 웨이브 스폰 https://youtu.be/c1PZmO8dYAo
- #9 충돌 통과 https://youtu.be/dTI5J4kps_o
- #10 이동 애니메이션 https://youtu.be/hFEmpV6KvVM
- #11 리그 몬스터 https://youtu.be/Y9fXvKX2HXA
- #12 영웅 꾸미기 https://youtu.be/__6UHZithtU
- #13 소환 GUI https://youtu.be/MGJXJ0JHvwk
- #14 상점 1 https://youtu.be/UVDlkL9WCPo
- #15 상점 2 ✔ https://youtu.be/4CKQo53FZww
- #16 장착 표시 https://youtu.be/nlGYi6Q-AIE
- #17 배치 https://youtu.be/yqASceCqPpo
- #18 배치 오류, 모바일 https://youtu.be/Ci4xOvnxEnA
- #19 코인 배치 https://youtu.be/Xj4rm4_k6mU
- #20 유닛 통과 https://youtu.be/_Sbp-DtpxXk
- #21 공격 ✔ https://youtu.be/0D7kUd8ZrwE
- #22 스탯 모듈 https://youtu.be/3fPzKUIH5FQ
- #23 처치 코인 ✔ https://youtu.be/xOmceVulg74
- #24 멈칫 버그 ✔ https://youtu.be/G9EsjWG8k4c
- #25 장착 표시 2 https://youtu.be/3P8Sbis_drM
- #26 웨이브 타이머 ✔ https://youtu.be/RNCHkirwOhk
- #27 범위 https://youtu.be/oBXdC-3tBac
- #28 업그레이드 GUI https://youtu.be/7vhYvCkX0GY
- #29 업그레이드/판매 ✔ https://youtu.be/cT98BECEESc
- #30 필수 기능 ✔ https://youtu.be/em8cThs6WG0
- #31 뽑기 ✔ https://youtu.be/ruy50CtQTG0
- #32 오류 수정 https://youtu.be/LI2DxK1Iv0w
- #33 클리어 보상 https://youtu.be/yzcDzX4duX8
- #34 유닛/맵 추가 https://youtu.be/0cxm2n-kI5I

공식 문서(2026-12-22 확인)
- https://create.roblox.com/docs/projects/teleport
- https://create.roblox.com/docs/production/monetization/paid-random-items (검색 요약으로 확인)
