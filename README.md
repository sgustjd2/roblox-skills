# roblox-skills

**로블록스 게임을 만들 때 Claude Code가 참고하는 한국어 스킬 40개**입니다.
설치해 두면 "출석 보상 만들어 줘", "모바일에서 렉 걸려" 같은 요청에 맞는 스킬을 Claude가 골라 읽습니다.

[설치](#설치) · [스킬 목록](#스킬-목록) · [읽기 전에](#읽기-전에)

## 설치

Claude Code에서 한 줄씩 입력합니다.

```
/plugin marketplace add sgustjd2/roblox-skills
```

```
/plugin install roblox-skills@roblox-skills
```

일부만 쓰려면 `skills/`에서 필요한 폴더를 내 프로젝트의 `.claude/skills/`에 복사합니다.

## 스킬 목록

| 분류 | 개수 | 이럴 때 |
|---|:-:|---|
| [기획](#기획) | 1 | 무엇을 만들지 정할 때 |
| [기초·작업 흐름](#기초작업-흐름) | 3 | Studio, Luau, AI 작업 환경을 익힐 때 |
| [방탈출](#방탈출) | 4 | 방, 퍼즐, 이야기를 만들 때 |
| [게임플레이](#게임플레이) | 13 | 장르와 시스템을 구현할 때 |
| [에셋·연출](#에셋연출) | 8 | 모델, 재질, 이펙트, 분위기를 만들 때 |
| [품질](#품질) | 3 | 보안, 렉, 번역을 챙길 때 |
| [성장·출시](#성장출시) | 8 | 저장, 과금, 배포, 지표를 다룰 때 |

스킬 이름 앞에는 모두 `roblox-`가 붙습니다. 이름을 누르면 본문이 열립니다.


### 기획

| 스킬 | 도와주는 일 |
|---|---|
| [game-planning](skills/roblox-game-planning/SKILL.md) | 시장 조사, 참고 게임 분석, 한 장 기획서, 첫 출시 범위 |

### 기초·작업 흐름

| 스킬 | 도와주는 일 |
|---|---|
| [studio-basics](skills/roblox-studio-basics/SKILL.md) | Studio 설치와 화면, 파트 다루기, 테스트, 저장·게시 |
| [luau-scripting](skills/roblox-luau-scripting/SKILL.md) | 스크립트 배치, Luau 문법, 리더보드, E키 상호작용, NPC 순찰 |
| [ai-rojo-workflow](skills/roblox-ai-rojo-workflow/SKILL.md) | Rojo 동기화, Studio MCP 연결, AI가 쓴 코드 검수 |

### 방탈출

| 스킬 | 도와주는 일 |
|---|---|
| [room-rules](skills/roblox-room-rules/SKILL.md) | 방 인원, 솔로·협동, 입장·이탈·재접속, 힌트 규칙 |
| [escape-puzzles](skills/roblox-escape-puzzles/SKILL.md) | 키패드, 암호, 열쇠 문, 순서 장치, 정답 숨기기 |
| [interior-building](skills/roblox-interior-building/SKILL.md) | 방·복도 비율, 벽·문 치수, 소품 배치 |
| [story-horror](skills/roblox-story-horror/SKILL.md) | 대화창, 컷신, 점프스케어, 도어즈류 방 생성 |

### 게임플레이

| 스킬 | 도와주는 일 |
|---|---|
| [part-gimmicks](skills/roblox-part-gimmicks/SKILL.md) | 움직이고 돌고 사라지는 파트, 텔레포트, 컨베이어 |
| [obby-builder](skills/roblox-obby-builder/SKILL.md) | 점프맵, 체크포인트, 용암, 스테이지 저장 |
| [character-systems](skills/roblox-character-systems/SKILL.md) | 이동속도, 점프, 달리기, 팀, 스폰, 어드민 |
| [gui-ui](skills/roblox-gui-ui/SKILL.md) | 버튼, HUD, 체력바, 로딩 화면, 모바일 비율 |
| [inventory-system](skills/roblox-inventory-system/SKILL.md) | 아이템 줍기, 장착, 저장, 인벤토리 창 |
| [round-lobby](skills/roblox-round-lobby/SKILL.md) | 라운드, 대기열, 카운트다운, 파티 텔레포트 |
| [combat-npc](skills/roblox-combat-npc/SKILL.md) | 몬스터 AI, 무기, 데미지, 드랍, 펫 |
| [tower-defense](skills/roblox-tower-defense/SKILL.md) | 웨이브, 유닛 배치, 업그레이드, 뽑기 |
| [tycoon-simulator](skills/roblox-tycoon-simulator/SKILL.md) | 드로퍼, 구매 버튼, 판매 루프, 가격 밸런스 |
| [placement-system](skills/roblox-placement-system/SKILL.md) | 가구·블록 배치, 미리보기, 회전, 배치 저장 |
| [vehicles](skills/roblox-vehicles/SKILL.md) | 자동차 바퀴·조향·서스펜션, 차량 소환 |
| [utility-systems](skills/roblox-utility-systems/SKILL.md) | 배고픔, 송금, 음성 채팅, 영상 재생 등 부가 기능 |
| [retention-systems](skills/roblox-retention-systems/SKILL.md) | 출석·오프라인 보상, 친구 초대, 강화 |
| [steal-game](skills/roblox-steal-game/SKILL.md) | 훔치기 장르: 들고 옮기기, 반납, 잠금 |

### 에셋·연출

| 스킬 | 도와주는 일 |
|---|---|
| [3d-assets](skills/roblox-3d-assets/SKILL.md) | 파트 모델링, 텍스처, FBX 가져오기, 터레인 |
| [blender-props](skills/roblox-blender-props/SKILL.md) | Blender로 로우폴리 소품 만들어 가져오기 |
| [pbr-materials](skills/roblox-pbr-materials/SKILL.md) | 사실적인 벽·바닥 재질, PBR 텍스처 |
| [ugc-accessory](skills/roblox-ugc-accessory/SKILL.md) | 마켓플레이스에 팔 액세서리 만들기 |
| [vfx](skills/roblox-vfx/SKILL.md) | 파티클, 빔, 트레일, 타격·폭발 효과 |
| [gfx-thumbnail](skills/roblox-gfx-thumbnail/SKILL.md) | 아이콘, 썸네일, GFX 렌더 |
| [animation](skills/roblox-animation/SKILL.md) | 애니메이션 제작·재생, 컷신 카메라 |
| [atmosphere-audio](skills/roblox-atmosphere-audio/SKILL.md) | 조명, 하늘, 낮밤, 배경음·효과음 |

### 품질

| 스킬 | 도와주는 일 |
|---|---|
| [security](skills/roblox-security/SKILL.md) | 리모트 검증, 치트 방어, 백도어 점검 |
| [performance](skills/roblox-performance/SKILL.md) | 렉·메모리 측정과 최적화 |
| [localization](skills/roblox-localization/SKILL.md) | 다국어 번역, 번역 테이블, 글자 잘림 |

### 성장·출시

| 스킬 | 도와주는 일 |
|---|---|
| [data-progression](skills/roblox-data-progression/SKILL.md) | 데이터 저장, 레벨, 퀘스트, 환생, 배지 |
| [monetization-design](skills/roblox-monetization-design/SKILL.md) | 무엇을 얼마에 팔지 정하는 과금 설계 |
| [purchase-processing](skills/roblox-purchase-processing/SKILL.md) | 영수증 처리, 중복·유실 방지 코드 |
| [monetization](skills/roblox-monetization/SKILL.md) | 게임패스, 상품, 기부, 광고, 수수료 |
| [deploy](skills/roblox-deploy/SKILL.md) | 개발·운영 분리, 자동 게시, 되돌리기 |
| [publishing](skills/roblox-publishing/SKILL.md) | 게시 설정, 연령 등급, 협업, 저작권 |
| [growth-analytics](skills/roblox-growth-analytics/SKILL.md) | 리텐션, 검색 노출, 썸네일 클릭률, A/B 테스트 |

## 읽기 전에

- [@YellotStudio](https://www.youtube.com/@YellotStudio)를 비롯한 제작자들의 영상과 Roblox 공식 문서를 정리했습니다. 출처는 각 스킬 끝에 있습니다.
- **대부분의 Luau 예제는 Studio에서 실행해 확인하지 않았습니다.** 쓰기 전에 검증하세요.
- 요금과 정책은 2026-12-22에 확인한 내용이며 바뀔 수 있습니다.
- 본문의 "예시 프로젝트"는 이 스킬을 만들 때 쓴 Rojo 방탈출 게임입니다. 게임 코드는 포함되지 않습니다.
