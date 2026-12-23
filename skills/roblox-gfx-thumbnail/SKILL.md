---
name: roblox-gfx-thumbnail
description: "로블록스 GFX·아이콘·썸네일 제작: 아바타 내보내기, Blender 포즈·라이트·카메라 렌더, 투명 배경, 아이콘 512x512, 썸네일 1920x1080, 영상 썸네일. GFX, render, thumbnail, game icon, Export Selection"
---
# 로블록스 GFX·아이콘·썸네일

## 언제 쓰나
게임 아이콘, 썸네일, 홍보 이미지, 상점 그림용 캐릭터 렌더가 필요할 때.
관련: `roblox-3d-assets`(모델·임포트), `roblox-publishing`(등록·광고), `roblox-animation`.

## 작업 순서

### 1. Studio에서 캐릭터 꺼내기
1. (선택) 아바타 편집기에서 체형을 블록형으로, 머리·팔다리 번들을 해제해 리그에 맞춘다.
2. Baseplate 새 장소. 캐릭터 불러오기: 영상은 `Load Character` 플러그인. 플러그인 없이 Command Bar(보강, 실행 미확인):
   `game.Players:CreateHumanoidModelFromUserIdAsync(유저ID).Parent = workspace`
   유저 ID는 프로필 URL의 숫자. 남의 아바타를 홍보물에 쓰려면 허락을 받는다.
3. Explorer에서 캐릭터 모델 우클릭 > `Export Selection` → OBJ 저장(텍스처 PNG가 같이 나온다. 같은 폴더에 둔다).

### 2. Blender 준비
- 영상은 Blender 2.91 + 외부 리그 파일(`RobloxRig_V4`, mediafire 링크)을 썼다. **개인 파일호스팅의 .blend는 신뢰할 수 없는 다운로드다.** 받지 않거나, 받는다면 사용자가 직접 출처를 확인하고 Blender의 "Auto Run Python Scripts"를 끈 상태로 연다. 대안: 내보낸 OBJ를 파트 단위로 직접 회전해 포즈를 잡거나 본을 직접 만든다(보강).
- 리그 사용 시 절차(화면 확인):
  1. 리그를 열고 기본 머리 메시 선택 → `X` 삭제.
  2. 몸통 메시 선택 → Shader Editor의 Texture 노드에서 내보낸 PNG를 연다.
  3. File > Import > Wavefront(.obj). 영상은 지오메트리 옵션에서 분리(Split) 체크 → 머리·헤어·액세서리가 따로 들어온다.
  4. 가져온 것 중 리그에 이미 있는 몸통·팔다리는 삭제, 머리·액세서리만 남긴다.
  5. 남긴 것을 Shift 다중 선택 → 우클릭 Set Origin > 질량 중심으로 → `G`/`R`로 머리 위치에 맞춘다.

### 3. 포즈
- Pose Mode로 전환, 컨트롤러(본)를 선택해 `R` 회전, `G` 이동. IK/FK 전환 컨트롤이 있다.
- 팔·다리를 좌우 비대칭으로, 몸통을 살짝 틀면 정면 뻣뻣한 자세보다 읽기 쉽다(보강).

### 4. 라이트·카메라·렌더
1. Object Mode. `Shift+A` > Light(영상: Point). 머리 위 앞쪽으로 옮기고 Object Data의 `Power`(화면 기본 100W)와 `Color`를 조절.
2. 뷰포트 셰이딩을 Rendered(오른쪽 끝 구)로 두고 확인. 렌더 엔진 `Eevee`.
3. `Shift+A` > Camera. 숫자패드 `0`으로 카메라 시점, `Shift+~`(Fly) 후 WASD로 구도 잡고 클릭으로 확정.
4. 투명 배경: Render Properties > Film > `Transparent` 체크.
5. `F12` 렌더 → Image > Save As → PNG(RGBA).

### 5. 합성·해상도
| 용도 | 규격 (2026-12-22 확인) |
|---|---|
| 아이콘 | 정사각형 512x512 이상. 150px로 줄여도 알아보이는지 확인 |
| 썸네일 | 16:9, 1920x1080 권장(다른 비율은 늘어남). jpg/png/gif/tga/bmp, 최대 10개, 홈 노출 최적화는 3MB 미만 2~5개 활성 |
| 영상 썸네일 | 무료, 월 3회 업로드 한도(검열 거절도 차감) |

- 이미지 편집기에서 투명 렌더 + 게임 배경(스크린샷) + 짧은 제목을 합성(보강).
- 등록: Creator Dashboard > 게임 > 시작 장소 설정의 Icon / Thumbnails. 검열 통과 후 노출.
- 영상 썸네일: Thumbnails의 미디어 유형 Video. 영상 방식은 유튜브 URL 입력(본인 영상만).

## 코드 패턴
게임 코드가 필요 없다. 게임 안 화면에서 캐릭터를 보여줄 때는 렌더 이미지 대신 `ViewportFrame`을 검토(보강, `roblox-gui-ui`).

## 함정·자주 나는 오류
- OBJ만 옮기고 PNG를 빼먹으면 회색/분홍으로 나온다.
- Import한 모델이 화면에 안 보임: 멀리 있거나 크기가 다르다. 선택 후 View Selected(숫자패드 `.`).
- 분리 옵션을 안 켜면 전체가 한 덩어리라 머리만 못 떼어낸다.
- Rendered 셰이딩에서 새까만 것은 라이트가 없거나 약한 것.
- JPG로 저장하면 투명 배경이 사라진다.
- 썸네일·아이콘 금지(공식): 과도한 유혈, 시청자·캐릭터를 겨눈 총, 훼손된 공포 캐릭터, 도박 장면, 민감 장소의 무기 등. 공포 테마도 이 기준을 지킨다.
- 게임에 없는 장면·과장된 그래픽으로 영상 썸네일을 만들면 거절된다. 이미지도 실제 게임과 맞춘다. 미완성 시나리오를 플레이 가능한 것처럼 그리지 않는다.

## 영상 방식과 현재 방식 차이
| 영상 방식 | 현재 방식 |
|---|---|
| Blender 2.91, 구 OBJ 임포터(지오메트리 Split) | 최신 Blender의 OBJ 임포터는 옵션 위치·이름이 다름(`Split by Object/Group`). 버전별 확인, 미확인 |
| `Load Character` 플러그인 | `Players:CreateHumanoidModelFromUserIdAsync` 또는 Avatar 탭 Rig Builder |
| 영상 썸네일 500 로벅스 | 무료(월 3회) |
| 게임 설정 창 안에서 썸네일 | Creator Dashboard |

## 검증
- 저장한 PNG를 열어 배경 투명, 잘림, 텍스처 누락 없음.
- 아이콘을 150x150으로 축소해 식별되는지.
- Dashboard에서 검열 승인 상태, 게임 페이지에서 비율이 안 깨지는지(Studio Play가 아니라 웹에서 확인).

## 출처 (✔ = 화면 확인)
- ✔ GFX 포즈·렌더 https://youtu.be/oAk9ul486b0
- ✔ 영상 썸네일 https://youtu.be/8Zu7Ee-xOQg
- 채널에서 GFX를 직접 다룬 영상은 위 1편뿐이다. 아이콘 제작 전용 영상은 확인하지 못했다.
- 공식: https://create.roblox.com/docs/production/promotion/thumbnails · https://create.roblox.com/docs/production/publishing/experience-icons (검색 결과 요약으로 확인) · https://create.roblox.com/docs/reference/engine/classes/Players
