---
name: roblox-studio-basics
description: "로블록스 스튜디오 설치, 화면, 파트 만들기/이동/크기/회전, 앵커, Baseplate, 그룹, 테스트, 저장/퍼블리시, 팀 작업, 툴박스 점검, 랙 줄일 때. Roblox Studio basics, part, anchor, publish"
---
# 로블록스 스튜디오 기초

## 언제 쓰나
Studio를 처음 켜거나, 맵을 손으로 배치하거나, 저장·배포·협업 문제를 풀 때.
관련: `roblox-part-gimmicks`(움직이는 파트), `roblox-obby-builder`(점프맵), `roblox-luau-scripting`(스크립트), `roblox-gui-ui`(화면 UI).

## 작업 순서

### 1. 설치와 화면
- create.roblox.com에서 Start Creating → RobloxStudio 설치 → 로그인 → New → Baseplate.
- 메뉴 이름이 문서·영상과 맞도록 영어 UI 권장: File > Studio Settings에서 언어 변경.
- 기본 창: Explorer(객체 트리), Properties(속성), Toolbox. 창이 없으면 View(최신 UI는 Window) 메뉴에서 연다.
- 카메라: `WASD` 이동, `E`/`Q` 상승/하강, 우클릭 드래그 회전, 휠 줌, `Shift` 느리게, `F` 선택 객체로 초점.

### 2. 파트
| 작업 | 방법 |
|---|---|
| 만들기 | Home > Part (Block, Sphere, Cylinder, Wedge, CornerWedge) |
| 선택 / 이동 / 크기 / 회전 | `Ctrl+1` / `Ctrl+2` / `Ctrl+3` / `Ctrl+4` |
| 복제 / 복사·붙여넣기 / 되돌리기 | `Ctrl+D` / `Ctrl+C`,`Ctrl+V` / `Ctrl+Z` |
| 여러 개 선택 | `Ctrl`+클릭, 또는 드래그 |
| 모델 안의 파트 하나 선택 | `Alt`+클릭 |
| Explorer 검색 | `Ctrl+Shift+X` |

- 미세 조절: Model 탭 Snap to Grid의 Move(studs)·Rotate(각도) 값을 바꾼다. 체크를 끄면 자유 이동.
- 겹쳐 놓으려면 Collisions를 끄고, 쌓거나 맞닿게 하려면 켠다.
- 주요 속성: `Anchored`(고정), `CanCollide`(false면 통과), `Transparency`(0 불투명 ~ 1 투명), `CastShadow`, `Color`, `Material`.
- **맵의 고정 지형은 전부 Anchored = true.** 안 하면 Play 때 떨어진다. 드래그로 전체 선택 → Anchor 버튼.
- 영상에서 Surface(스터드) 도구가 사라진 뒤의 대안: MaterialVariant/Texture를 쓴다(Material Manager). Toolbox 스터드는 아래 점검 후 사용.
- Baseplate 삭제: Explorer에서 Baseplate 선택 → `Delete`. 잠겨 있어 화면 클릭으로는 안 잡힌다.

### 3. 그룹과 정리
- 묶기 `Ctrl+G`, 해제 `Ctrl+U`. 모델 이름을 바로 붙인다(`MovingPlatform`, `Stage03`).
- Explorer에서 Folder로 스테이지·기믹별 분류(보강).
- 모델을 코드로 옮길 거면 `PrimaryPart`를 지정한다.

### 4. 툴박스(프리 모델) 점검 — 필수
- 넣기 전 평점·제작자 확인, 넣은 뒤 Explorer에서 모델을 전부 펼쳐 `Script`/`LocalScript`/`ModuleScript`를 연다.
- 위험 신호: `require(숫자ID)`, `getfenv`, `loadstring`, 읽기 어려운 문자열, 모델 용도와 무관한 스크립트. `Ctrl+Shift+F`(전체 스크립트 검색)로 찾는다(보강).
- 필요 없는 스크립트는 지운다. "백신 플러그인"도 외부 코드이므로 믿고 맡기지 않는다(보강).
- 모르는 무료 획득/구매 팝업이 뜨면 해당 모델의 스크립트를 의심한다.
- 툴박스 모델만 조립한 맵은 다른 게임과 구별되지 않는다. 핵심 지형은 직접 만든다.
- 편의 플러그인 예: GapFill, AutoScale Lite. 설치 전 제작자 확인(보강).

### 5. 테스트
| 방법 | 용도 |
|---|---|
| Play | 내 캐릭터로 확인 |
| Play Here | 현재 카메라 위치에서 시작 |
| Run | 캐릭터 없이 물리·서버 스크립트 확인 |
| Test 탭 > Clients and Servers | 플레이어 2명 이상 동작 확인 |
| Device Emulator | 모바일 화면·터치 확인 |
| Publish 후 실제 접속 | 저장(DataStore)·결제·텔레포트 최종 확인 |

Play 중 바꾼 속성은 Stop하면 사라진다(보강).

### 6. 저장·배포
- 플레이 가능하게 하려면 **File > Publish to Roblox**(`Alt+P`). "Save to Roblox"만 하면 "start place is not published" 오류로 접속이 안 될 수 있다.
- 그룹 소유 게임: 게시 창의 Creator에서 그룹 선택(소유자 변경은 나중에 어려우니 처음에 정한다).
- 공개 여부·서버 인원·지원 기기는 Game Settings 또는 Creator Dashboard에서 설정.
- DataStore를 Studio에서 쓰려면 Game Settings > Security의 API Services 접근을 켠다. 실서비스 데이터에 쓰므로 테스트용 place 권장(보강).
- 잘못 업데이트했으면 Creator Dashboard(또는 Studio의 Version History)에서 이전 버전으로 되돌리고 다시 Publish.
- 삭제는 완전 삭제가 아니라 보관(Archive)·비공개다.

### 7. 팀 작업
- Collaborate 버튼에서 친구를 편집자로 초대(친구 관계 필요). 그룹 게임은 그룹 역할의 편집 권한을 준다.
- Team Create에서 스크립트 수정이 반영되지 않으면 Drafts 창에서 Commit 한다. 최신 협업 편집 설정에 따라 다를 수 있음(미확인).

### 8. 랙 줄이기
- 정적 파트는 Anchor, 쓰지 않는 파트·모델 삭제, 파트 수를 줄인다(영상의 수만 개 기준은 경험치, 미확인).
- 필요 없으면 `Lighting.GlobalShadows` 또는 파트의 `CastShadow` 끄기.
- Union·고해상도 MeshPart 남용 금지, 쓸모없는 Humanoid와 대기 없는 `while` 루프 제거.

## 코드 패턴
예시 프로젝트는 Rojo 7.8이다: `src/shared` → ReplicatedStorage.Shared, `src/server` → ServerScriptService.Server, `src/client` → StarterPlayerScripts.Client. **코드는 파일로 작성**하고 Studio에서 직접 만든 스크립트는 저장소에 남지 않는다. Workspace의 파트는 `default.project.json`에 매핑되어 있지 않으므로 Studio 저장 파일에 있거나 코드로 생성해야 한다.

반복 배치는 코드로(서버 Script, `src/server/BuildStairs.server.luau` 예):
```lua
local folder = Instance.new("Folder")
folder.Name = "Stairs"
folder.Parent = workspace

for i = 1, 10 do
	local step = Instance.new("Part")
	step.Size = Vector3.new(6, 1, 4)
	step.Position = Vector3.new(0, i * 2, i * 5)
	step.Anchored = true
	step.Parent = folder -- 속성을 다 정한 뒤 Parent
end
```

## 함정·자주 나는 오류
- Anchor 누락으로 Play 때 맵이 무너짐.
- Collisions 상태를 모르고 파트가 겹치거나 튀어 오름.
- Publish 안 하고 Save만 함.
- 프리 모델 스크립트 미점검(백도어).
- Studio에서 고친 Rojo 관리 스크립트가 동기화 때 덮어써짐(보강).

## 영상 방식과 현재 방식
| 영상 방식 | 현재 방식 |
|---|---|
| Surface 도구로 스터드 표면 | MaterialVariant / Texture |
| 상단 View·Model 탭 배치(2021~2023 화면) | 리본이 개편됨. 없으면 검색·Window 메뉴 확인(정확한 위치 미확인) |
| Script Commit 버튼 | Drafts 창 / 협업 편집(미확인) |
| 신규 게임 연령 제한 안내(2026 영상 ItLfZ0ix-2Q) | 정책은 바뀔 수 있으니 공식 문서 확인(미확인) |

## 검증
- Play: 맵이 그대로 서 있고, 통과해야 하는 파트만 통과된다.
- Output 창에 빨간 오류가 없다.
- 2인 테스트에서 배치가 동일하게 보인다.
- Publish 후 로블록스 앱에서 접속된다.

## 출처
✔ = 화면 캡처로 확인
- https://youtu.be/jfMEnZ2lkQM ✔
- https://youtu.be/feOt0JI3NqM ✔
- https://youtu.be/1i7SQ-K4zRI ✔
- https://youtu.be/Q7eRhscnplI ✔
- https://youtu.be/nT5Qh_tt8Qg ✔
- https://youtu.be/A6qy2pqCWcQ ✔
- https://youtu.be/PspBBhn66pQ ✔
- https://youtu.be/2xPTsDfydac ✔
- https://youtu.be/OoHg1yfkyYY ✔
- https://youtu.be/mwFIyUdtImE
- https://youtu.be/qk6oSV7HlBU
- https://youtu.be/toeeAbE6wVw
- https://youtu.be/CNIVLUUahuI
- https://youtu.be/YfxMrp8hwqI
- https://youtu.be/_UQb31vQqJ0
- https://youtu.be/Rw5cbXgGW8A
- https://youtu.be/6WXhUhZdBCM
- https://youtu.be/6wgLAPqHCAw
- https://youtu.be/J7RVD-6VJkg
- https://youtu.be/7mdV3QeCsdU
- https://youtu.be/e-q-_E8pkyM
- https://youtu.be/T4lPvTgJRx0
- https://youtu.be/PMJUYAoQ2GQ
- https://youtu.be/MRwBzoMD_JA
- https://youtu.be/MsqsruGPGiQ
- https://youtu.be/92M-yWxfoP0
- https://youtu.be/2UEV36k_uFg
- https://youtu.be/VElh05D6r3E
- https://youtu.be/uBky6-qo04Y
- https://youtu.be/DFB5QGXPrHs
- https://youtu.be/ikwXM2W7YOo
- https://youtu.be/cHHEImsL3-o
- https://youtu.be/vkQTPonBSQY
- https://youtu.be/ItLfZ0ix-2Q
