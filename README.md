# roblox-skills

로블록스 게임 제작용 Claude Code 스킬 40개 (한국어). 기획, 게임플레이, 에셋, 보안, 과금, 출시까지 다룹니다.

## 설치

Claude Code에서:

```
/plugin marketplace add sgustjd2/roblox-skills
/plugin install roblox-skills@roblox-skills
```

플러그인 없이 쓰려면 `skills/`의 필요한 폴더를 프로젝트의 `.claude/skills/`에 복사합니다.

## 읽기 전에

- 주로 [@YellotStudio](https://www.youtube.com/@YellotStudio)를 비롯한 제작자들의 영상과 Roblox 공식 문서를 정리한 것입니다. 각 스킬 끝에 출처가 있습니다.
- 대부분의 Luau 예제는 Studio에서 실행해 확인하지 않았습니다. 쓰기 전에 검증하세요.
- 요금·정책은 2026-12-22 확인 기준이며 바뀔 수 있습니다.
- 본문의 "예시 프로젝트"는 이 스킬을 만들 때 쓴 Rojo 방탈출 게임입니다. 그 게임의 코드는 포함되지 않습니다.

## 스킬 목록

### 기획

| 스킬 | 내용 |
|---|---|
| [roblox-game-planning](skills/roblox-game-planning/SKILL.md) | 로블록스 게임을 만들기 전 기획: 시장 조사, 검색 키워드 빈자리, 참고 게임 분석, 한 장 기획서, AI(Codex·Claude)에게 줄 개발 명세와 테스트 목록, 첫 출시 범위. market research, keyword, one-pager, game design doc, spec, MVP, incremental, genre |

### 기초·작업 흐름

| 스킬 | 내용 |
|---|---|
| [roblox-studio-basics](skills/roblox-studio-basics/SKILL.md) | 로블록스 스튜디오 설치, 화면, 파트 만들기/이동/크기/회전, 앵커, Baseplate, 그룹, 테스트, 저장/퍼블리시, 팀 작업, 툴박스 점검, 랙 줄일 때. Roblox Studio basics, part, anchor, publish |
| [roblox-luau-scripting](skills/roblox-luau-scripting/SKILL.md) | 로블록스 스크립트 작성 기초. 익스플로러, Script/LocalScript/ModuleScript 배치, Luau 문법, 개체 찾기, leaderstats 리더보드, ProximityPrompt(E키 문·상점·GUI), PathfindingService NPC 순찰. Roblox Luau scripting, output 오류 |
| [roblox-ai-rojo-workflow](skills/roblox-ai-rojo-workflow/SKILL.md) | AI로 로블록스 개발: Rojo+VS Code 동기화, Claude Code·Codex와 Studio MCP 연결, AI가 쓴 Luau 검수, ChatGPT 스크립트 오류, Rojo가 파트를 지움, PR·CI 배포. rojo serve, project.json, MCP server, ignoreUnknownInstances, code review |

### 방탈출

| 스킬 | 내용 |
|---|---|
| [roblox-room-rules](skills/roblox-room-rules/SKILL.md) | 방 인원과 게임 룰 정하기: 방당 몇 명, 서버 최대 인원, 솔로·협동, 파티·방장·준비, 시작 후 입장, 이탈·재접속, 힌트·제한 시간·실패, 단서 공유, 매칭. room size, party, max players, co-op rules, rejoin, host, matchmaking |
| [roblox-escape-puzzles](skills/roblox-escape-puzzles/SKILL.md) | 로블록스 방탈출 퍼즐: 키패드·비밀번호 문, 암호문, 열쇠·키카드 문, 순서 맞추기, 퍼즐 단계·상태, 힌트, 협동, 타이머, 정답 서버 보관. 새 방·퍼즐을 추가할 때. escape room, keypad, code door, keycard, puzzle, hint, co-op |
| [roblox-interior-building](skills/roblox-interior-building/SKILL.md) | 로블록스 방·실내·복도 짓기: 비율, 벽·문·창문 치수, 그리드 스냅, 모듈 반복, 몰딩 디테일, 소품 배치, 시선 차단, 가짜 그림자, 초보 빌더 실수 점검. interior, room, building, snap increment, modular kit, trim, prop placement, sightline, fake ambient occlusion |
| [roblox-story-horror](skills/roblox-story-horror/SKILL.md) | 스토리·공포 게임 연출: NPC 대화창(타이핑), 비공개 서버/파트 텔레포트, 컷신 카메라, 1인칭, 점프스케어, 도어즈류 방 생성·옷장 숨기·몬스터. dialogue, TeleportAsync, cutscene, first person, jumpscare, Doors |

### 게임플레이

| 스킬 | 내용 |
|---|---|
| [roblox-part-gimmicks](skills/roblox-part-gimmicks/SKILL.md) | 파트 기믹 만들 때: 움직이는/회전하는/사라지는 파트, 터치 버튼, 텔레포트, 컨베이어, 속도·점프 파트, 사다리. Roblox moving platform, spinner, fading part, button, teleport, conveyor, speed pad |
| [roblox-obby-builder](skills/roblox-obby-builder/SKILL.md) | 점프맵/타워/파쿠르 만들 때: 체크포인트, 스테이지 저장, 킬 파트, 차오르는 용암, 난이도, 스테이지 스킵 판매, 라운드 맵 투표. Roblox obby, tower, checkpoint, kill brick, lava, stage skip, map vote |
| [roblox-character-systems](skills/roblox-character-systems/SKILL.md) | 로블록스 플레이어/캐릭터 설정: 이동속도, 점프(2단점프·점프금지), 쉬프트 달리기, 카메라, 캐릭터 크기, R6/R15, 팀, 스폰, 리스폰, 아이템·인벤토리, 버블챗, 어드민, 밴. WalkSpeed, JumpPower, Team, SpawnLocation, Tool, TextChatService |
| [roblox-gui-ui](skills/roblox-gui-ui/SKILL.md) | 로블록스 GUI/UI를 만들거나 고칠 때 사용. ScreenGui, SurfaceGui, BillboardGui, 버튼, HUD, 체력바, 로딩화면, 플레이 화면, 모바일 비율, 트윈 효과, UICorner, UIStroke, UIGradient, UIScale, AspectRatio. |
| [roblox-inventory-system](skills/roblox-inventory-system/SKILL.md) | 로블록스 커스텀 인벤토리 제작: 아이템 목록 데이터, 줍기, 겹치기·용량, 장착 슬롯, 버리기, 저장, 인벤토리 창·검색·분류, 기본 핫바 숨기기. inventory, backpack, hotbar, equip, stack, item data, DataStore, UIGridLayout, Tool |
| [roblox-round-lobby](skills/roblox-round-lobby/SKILL.md) | 라운드제·로비 대기열 제작: 인터미션, 카운트다운, 생존자·승자 판정, 중도 입장·이탈 처리, 대기 발판 인원·타이머, 나가기 버튼, 예약 서버 파티 텔레포트와 실패 재시도. round system, intermission, lobby queue, matchmaking, ReservedServerId |
| [roblox-combat-npc](skills/roblox-combat-npc/SKILL.md) | 로블록스 전투·NPC 제작: 몬스터 리그, 좀비, 추적·배회 AI, Pathfinding, 칼·총·스킬, 데미지, 킬파트, 체력바·네임태그, 팀킬 방지, 킬로그, 확률 드랍, 펫. keywords: monster, mob AI, combat, weapon tool, health bar, loot drop, pet follow |
| [roblox-tower-defense](skills/roblox-tower-defense/SKILL.md) | 로블록스 타워디펜스(타디) 제작 시 사용. 맵, 웨이포인트, 웨이브, 몬스터, 유닛(영웅) 배치, 공격, 업그레이드, 판매, 상점, 뽑기, 클리어 보상, 로비 텔레포트. Tower defense, waypoint, wave spawner, placement, TeleportAsync |
| [roblox-tycoon-simulator](skills/roblox-tycoon-simulator/SKILL.md) | 로블록스 타이쿤·시뮬레이터 제작: 드로퍼, 컨베이어, 수집기, 구매 버튼, 해금 순서, 타이쿤 소유, 클릭 수집·판매 루프, 가방 용량, 업그레이드, 구역 해금, 가격 밸런스. keywords: tycoon, dropper, upgrader, simulator, clicker, sell, economy balance |
| [roblox-placement-system](skills/roblox-placement-system/SKILL.md) | 로블록스 설치·건축 시스템: 가구/블록 그리드 배치, 고스트 미리보기, 회전, 철거, 플롯(땅) 배정, 서버 검증, 배치 저장·불러오기. keywords: placement system, grid snap, ghost preview, plot, furniture, building, Bloxburg, Build a Boat |
| [roblox-vehicles](skills/roblox-vehicles/SKILL.md) | 로블록스 자동차·탈것 제작: VehicleSeat, 바퀴 모터와 조향, 서스펜션 스프링, A-Chassis에 차체 얹기, 자동차 소환 GUI, 네트워크 소유권. keywords: car, vehicle, chassis, HingeConstraint, SpringConstraint, suspension, spawner, A-Chassis |
| [roblox-utility-systems](skills/roblox-utility-systems/SKILL.md) | 로블록스 부가 기능: 배고픔, 실제 시간 시계, CCTV, 송금, 플레이타임 순위, 그룹 랭크 태그, 엎드리기, 쉬프트락 키, 음성 채팅, 신규 계정 제한, 세로 화면 문제, 서버/시스템 메시지, 게임 내 영상, 유료 입장, 폰트, HD Admin, ACS, 아바타 편집기. hunger, Robux transfer, VideoFrame, voice chat |
| [roblox-retention-systems](skills/roblox-retention-systems/SKILL.md) | 다시 들어올 이유 만들기: 출석 보상, 오프라인 보상, 친구 초대, 강화 성공·실패·파괴, D1·D7 리텐션, 다음 목표. daily reward, offline earnings, invite prompt, PromptGameInvite, enhance, upgrade, streak, retention |
| [roblox-steal-game](skills/roblox-steal-game/SKILL.md) | 훔치기(steal) 장르 만들기: 남의 기지·둥지에서 아이템 가져오기, 들고 이동, 반납, 방어·잠금, 소유권, 둥지 꾸미기 패스. steal a brainrot, steal an egg, base, carry, deposit, lock |

### 에셋·연출

| 스킬 | 내용 |
|---|---|
| [roblox-3d-assets](skills/roblox-3d-assets/SKILL.md) | 로블록스 에셋 제작: 파트 모델링, 구멍 뚫기(Union/Negate), 이미지·텍스처·데칼, 3D 글자, 장신구 Accessory, 팀 옷, Blender FBX 임포트, 터레인, 툴박스 무료 모델 점검, 저작권. CSG, SurfaceGui, MeshPart, Import 3D |
| [roblox-blender-props](skills/roblox-blender-props/SKILL.md) | Blender로 로블록스 게임용 로우폴리 소품을 만들어 Studio로 가져올 때: 모델링, 팔레트 텍스처, UV, 노멀 뒤집힘, 원점·스케일 적용, FBX/GLB 내보내기, 3D Importer, 삼각형 한도. low poly, Blender export, MeshPart, Reimport |
| [roblox-pbr-materials](skills/roblox-pbr-materials/SKILL.md) | 로블록스 사실적인 재질·PBR 텍스처: 벽·바닥 커스텀 재질, SurfaceAppearance, MaterialVariant, MaterialService, 재질 관리자, 노멀·러프니스·메탈니스 맵, 해상도, StudsPerTile, 색 바꾸기, 투명 잎, 발광. PBR, texture map, normal OpenGL, override, tiling |
| [roblox-ugc-accessory](skills/roblox-ugc-accessory/SKILL.md) | 로블록스 마켓플레이스에 팔 UGC 리지드 액세서리(모자·머리핀·어깨)를 만들고 등록할 때: 크기 한도, 부착점, Accessory Fitting Tool, UGC Validation, 썸네일, 업로드비, 선납금, 가격. UGC, rigid accessory, HatAttachment, publishing advance |
| [roblox-vfx](skills/roblox-vfx/SKILL.md) | 로블록스 이펙트(VFX) 제작: 파티클, 빔, 레이저, 트레일, 오라, 타격·폭발 효과, 플립북, 이펙트 재생·정리, 모바일 부하. ParticleEmitter, Beam, Trail, Attachment, Flipbook, Emit, LightEmission, Squash |
| [roblox-gfx-thumbnail](skills/roblox-gfx-thumbnail/SKILL.md) | 로블록스 GFX·아이콘·썸네일 제작: 아바타 내보내기, Blender 포즈·라이트·카메라 렌더, 투명 배경, 아이콘 512x512, 썸네일 1920x1080, 영상 썸네일. GFX, render, thumbnail, game icon, Export Selection |
| [roblox-animation](skills/roblox-animation/SKILL.md) | 로블록스 애니메이션: Animation Editor, Moon Animator 2, 업로드 ID·재생, 걷기 애니 교체, 춤추는 동상, 댄스 버튼, 도구 휘두르기, 컷신 카메라, 영상 모션 캡처. Animator, AnimationTrack, cutscene, TweenService, emote |
| [roblox-atmosphere-audio](skills/roblox-atmosphere-audio/SKILL.md) | 로블록스 분위기·연출: 조명, 그림자, 낮밤, 어둡게, 하늘/구름, BGM/효과음, 음악 끄기 버튼, 파티클, 공포 분위기. Lighting, ClockTime, PointLight, Sky, Clouds, ColorCorrection, Sound, ParticleEmitter |

### 품질

| 스킬 | 내용 |
|---|---|
| [roblox-security](skills/roblox-security/SKILL.md) | 로블록스 보안·치트 방어: RemoteEvent/RemoteFunction 검증, 속도 제한, 서버 권한, 스피드·플라이 핵 대응, 네트워크 소유권, 비밀값·API 키 위치, 백도어 점검, 출시 전 보안 점검. exploit protection, anti-cheat, rate limit, server authority, secrets |
| [roblox-performance](skills/roblox-performance/SKILL.md) | 로블록스 최적화: 렉, 프레임 드랍, 메모리, 튕김, 로딩 느림, 모바일 끊김을 측정하고 고칠 때. MicroProfiler, StreamingEnabled, draw call, CollisionFidelity, RenderFidelity, CastShadow, BulkMoveTo, 네트워크 |
| [roblox-localization](skills/roblox-localization/SKILL.md) | 로블록스 게임 번역·다국어: 한글/영문 UI, 자동 번역, 자동 텍스트 캡처, 번역 테이블 CSV, 이미지 번역, 번역 안 됨·글자 잘림. localization, LocalizationService, Translator, AutoLocalize, FormatByKey, LocaleId, MaxVisibleGraphemes |

### 성장·출시

| 스킬 | 내용 |
|---|---|
| [roblox-data-progression](skills/roblox-data-progression/SKILL.md) | 로블록스 저장·성장 시스템: DataStore 데이터 저장, leaderstats 리더보드, 배지, 코드 입력, 레벨·경험치, 퀘스트, 환생, 팀 저장, 레벨/배지 문. keywords: DataStoreService, UpdateAsync, BadgeService, redeem code, quest, rebirth |
| [roblox-monetization-design](skills/roblox-monetization-design/SKILL.md) | 로블록스 과금 설계: 무엇을 얼마에 언제 팔지, 패스/프로덕트/구독/비공개 서버 선택, 방탈출 상품 구성, 가격 정하기, 구매 화면 위치, 지역 가격·가격 실험, 확률형 회피, 상품 기획표. monetization design, pricing, game pass, subscription, private server |
| [roblox-purchase-processing](skills/roblox-purchase-processing/SKILL.md) | 로블록스 결제 처리 코드: 영수증 중복·유실 방지, ProcessReceipt와 BindReceiptHandler, 패스 소유·무료 체험, 구독 갱신·해지, 비공개 서버 구매창, 가격 표시, 결제 테스트. receipt, PurchaseId, UserOwnsGamePassAsync, GetPassOwnershipAsync, subscription |
| [roblox-monetization](skills/roblox-monetization/SKILL.md) | 로블록스 수익화: 게임패스, 디벨로퍼 프로덕트 ProcessReceipt, 기부·팁, 로벅스/코인 상점, 셔츠 판매, 광고 홍보·몰입형 광고, 수수료·정책. keywords: MarketplaceService, game pass, developer product, donation, shop, ads, DevEx |
| [roblox-deploy](skills/roblox-deploy/SKILL.md) | 로블록스 배포 절차: 개발·검증·운영 게임 분리, Rojo 빌드, Open Cloud 자동 게시, GitHub Actions, 서버 재시작, 되돌리기, Config로 기능 켜기, 저장 데이터 변경, 공개 단계, 출시 점검표. deploy, release, CI/CD, rollback, restart servers, ConfigService |
| [roblox-publishing](skills/roblox-publishing/SKILL.md) | 로블록스 출시 운영: 게임 업로드/게시, 게임 설정, 그룹·협업(Team Create), 아이콘·썸네일, 광고/홍보, 저작권, 연령 등급, 확률 공개. publish, Creator Hub, maturity questionnaire, Ads Manager, DevEx |
| [roblox-growth-analytics](skills/roblox-growth-analytics/SKILL.md) | 로블록스 게임 성장·분석: 플레이어가 안 옴, 리텐션 D1/D7/D30, 세션 시간, 추천 알고리즘, 검색 노출, 썸네일 클릭률, 퍼널, 광고 실험, A/B 테스트. retention, AnalyticsService, funnel, Home Recommendations, PTR, CTR, CPP, Experiments |
