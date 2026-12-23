---
name: roblox-3d-assets
description: "로블록스 에셋 제작: 파트 모델링, 구멍 뚫기(Union/Negate), 이미지·텍스처·데칼, 3D 글자, 장신구 Accessory, 팀 옷, Blender FBX 임포트, 터레인, 툴박스 무료 모델 점검, 저작권. CSG, SurfaceGui, MeshPart, Import 3D"
---
# 로블록스 3D 에셋 제작

## 언제 쓰나
파트·메시·이미지·장신구·지형 같은 월드 에셋을 만들거나 가져올 때.
장신구, 팀 옷, 지형, Blender 임포트 상세는 [reference.md](reference.md).
관련: `roblox-gfx-thumbnail`(GFX·아이콘), `roblox-animation`, `roblox-studio-basics`(파트 조작), `roblox-atmosphere-audio`, `roblox-story-horror`(점프스케어).

## 작업 순서

### 1. 파트 기본 모델링
- Part 삽입 → Move/Scale/Rotate. 스냅(Model 탭 Move 1 stud, Rotate 45°)으로 맞춘다. 고정물은 `Anchored=true`.
- 색·재질: Properties의 `Color`, `Material`(Wood Planks, Metal, Neon 등). `Neon`은 발광 표현. 재질 되돌리기는 `Plastic`.
- 테두리: 파트 하위에 `SelectionBox` 추가 → `Adornee`에 그 파트 지정 → `Color3`, `LineThickness`(영상 화면 0.15). `Adornee`가 비면 안 보인다. 상호작용 강조는 `Highlight`가 간단하다(보강, 동시 표시 수 제한 있음).

### 2. 구멍 뚫기·잘라내기 (Solid Modeling)
1. 본체 파트를 만들고, 깎아낼 모양의 파트를 겹친다. **깎는 파트는 본체 앞뒤로 조금 튀어나오게** 해야 깔끔하게 뚫린다.
2. 색은 연산 전에 정한다(본체에 원하는 색).
3. 깎는 파트 선택 → Model 탭 `Negate`(반투명 빨강 `NegativePart`).
4. Ctrl 클릭으로 둘 다 선택 → `Union`. 되돌리기는 `Separate`, `Negate`한 파트도 원상 복구 가능.
- 원통·구로도 깎을 수 있고, 결과물을 다시 깎을 수 있다.
- **플레이어가 통과해야 하는 문·터널은 Union 하지 말고 파트 4개(위·아래·좌·우)를 둘러 만든다.** 영상에서도 Union 구멍은 캐릭터가 뜨거나 걸리는 문제가 있었다. 꼭 Union이면 `CollisionFidelity = PreciseConvexDecomposition`(보강).
- 색이 면마다 다르게 남는 게 싫으면 `UsePartColor=true`. 결과 삼각형 20,000 초과 시 단순화되거나 실패한다.

### 3. 파트에 이미지 넣기
| 방법 | 위치 | 언제 |
|---|---|---|
| `Decal` | Part 하위, `Face`, `Texture` | 그림 한 장 |
| `Texture` (보강) | Part 하위, `StudsPerTileU/V` | 벽지·바닥 반복 |
| `SurfaceGui` + `ImageLabel` | Part 하위 | 한 면에 여러 장·글자·버튼 |
| Toolbox Images 클릭 적용 | 선택 파트 | 시안용 (권리 확인 필요) |

SurfaceGui: `Face`를 보이는 면으로 맞추고(안 보이면 뒷면에 붙은 것), ImageLabel `Size={1,0},{1,0}`, `Image`에 업로드한 이미지 ID. 두 장을 나눌 때는 Size의 X scale을 0.5처럼 나눈다. 투명 PNG는 `BackgroundTransparency=1`.
이미지 업로드는 게시(Publish)된 게임에서 Asset Manager 또는 Creator Dashboard로 한다. 검열 통과 전에는 안 보인다.

### 4. 글자
- 3D 입체 글자: 플러그인 `ThreeDText`(영상: roblox.com/library/2273628561). 입력, 폰트, Thickness, Scale 설정 후 생성 → Move로 배치. **영상 시점 기준 한글 미지원(물음표 출력)**. 현재 지원 여부 미확인.
- 한글은 Part + `SurfaceGui` + `TextLabel`(`TextScaled=true`, `BackgroundTransparency=1`, 글씨가 작으면 `PixelsPerStud` 낮춤). 입체 한글이 필요하면 Blender Text → 메시 변환 → FBX(보강).

### 5. 외부 메시 (Blender) 가져오기
`.fbx` / `.obj` / `.gltf(.glb)`를 File > Import(3D Importer, 화면의 `Import 3D` 버튼)로 넣는다. 메시 1개당 삼각형 20,000 이하. Low-poly로 만들어 렉을 줄인다. 설정·내보내기 절차는 reference.md.

### 6. Toolbox 무료 모델 점검 (필수)
1. 삽입 직후 Explorer에서 모델을 끝까지 펼쳐 `Script`/`LocalScript`/`ModuleScript`를 모두 확인한다. 의자·나무·장식에 스크립트가 있으면 대개 불필요하니 삭제.
2. Find All(Ctrl+Shift+F)로 `require(`, `getfenv`, `loadstring`, `HttpService`, `InsertService`, `TeleportService`, `PromptPurchase`, `PromptProductPurchase` 검색(보강). 숫자 ID `require`, 난독화, 긴 공백 뒤 코드는 삭제.
3. Play로 원치 않는 구매창("Take Free" 등)·팝업·텔레포트가 뜨는지 본다. 영상 사례가 구매창을 띄우는 의자였다.
4. 좋아요 수·인증 마크는 참고만 한다. "바이러스 탐지 플러그인"도 다 잡지 못하며 플러그인 자체도 신뢰 확인이 필요하다.

### 7. 저작권
- 음악·이미지·메시는 본인 제작 또는 사용 허락이 있는 것만. Roblox 제공(라이선스) 오디오는 Roblox 안에서만 사용.
- 오디오 업로드: mp3/ogg/wav/flac, 20MB·7분 미만. 무료 한도(30일 기준 ID 인증 2,000개, 미인증 100개). 업로드 오디오는 기본 비공개라 게임에 사용 권한을 부여해야 할 수 있다.
- 역사 시나리오의 기록물 원문·사진은 상업 이용 권리를 확인하기 전 사용 금지.

## 코드 패턴
배치: Rojo에서는 `src/server`(ServerScriptService), `src/client`(StarterPlayerScripts). 파트 안 스크립트 대신 CollectionService 태그로 묶는 편이 관리하기 쉽다(보강).

타이핑 전광판 + 색 순환: Script(ServerScriptService), 파트에 태그 `Signboard`.
```lua
local CollectionService = game:GetService("CollectionService")
local LINES = { "첫 번째 안내", "두 번째 안내" }

for _, part in CollectionService:GetTagged("Signboard") do
	local label = part:FindFirstChildWhichIsA("TextLabel", true)
	task.spawn(function()
		while part.Parent do
			for _, line in LINES do
				label.Text = line
				for i = 1, utf8.len(line) do
					label.MaxVisibleGraphemes = i -- 한글이 깨지지 않는다
					task.wait(0.05)
				end
				task.wait(1)
			end
			part.Color = Color3.fromHSV(math.random(), 0.8, 1)
		end
	end)
end
```

## 함정·자주 나는 오류
- `string.sub`로 한글 타이핑을 만들면 바이트 단위로 잘려 깨진다.
- Negate만 하고 Union을 안 하면 구멍이 안 생긴다. 깎는 파트 면이 본체 면과 딱 겹치면 잔면이 남는다.
- Union하면 파트별 재질이 통일될 수 있다. 재질이 섞인 장신구·소품은 Weld + Model로 묶는다.
- 이미지가 안 보임: 반대쪽 `Face`, 검열 대기, 다른 계정 소유 비공개 에셋.
- Decal ID와 Image ID는 다를 수 있다. Properties에 붙여넣으면 Studio가 바꿔 주지만 코드에는 변환된 ID를 쓴다(보강).

## 영상 방식과 현재 방식 차이
| 영상 방식 | 현재 방식 |
|---|---|
| `wait()` | `task.wait()` |
| `while true do ... string.sub(text,1,i)` | `MaxVisibleGraphemes` |
| `BrickColor.Random()` 루프 | `Color3.fromHSV` |
| Model 탭 Union/Negate | 동일. `Intersect` 추가, 런타임은 `GeometryService` |
| 음원 업로드 로벅스 결제(길이별) | 월 한도 내 무료 |
| 이미지 추가 = 게시 후 속성창 "Add Image" | Asset Manager / Creator Dashboard 업로드 후 ID |

## 검증 (Studio Play)
- 구멍·터널을 캐릭터로 직접 지나가 본다(View/Test에서 충돌 형상 표시 가능).
- 이미지·글자가 정면, 모바일 에뮬레이터에서 보이는지.
- Output에 에셋 로드 실패, 권한 오류가 없는지. 무료 모델 삽입 후 구매창·팝업 없는지.
- 장신구·팀 옷은 reference.md의 검증 항목.

## 출처 (✔ = 화면 확인)
- ✔ 구멍 https://youtu.be/y3kFerwoLSo · ✔ 잘라내기 https://youtu.be/wjHMaOovqyo
- ✔ 이미지 https://youtu.be/01nOrOjEoKw · ✔ 테두리 https://youtu.be/xXDFBpNOuMo
- ✔ 3D 글자 https://youtu.be/Q13vEOYyky8 · ✔ 색·재질 https://youtu.be/PjtG-ED43DU
- 타이핑 전광판 https://youtu.be/19MnEhUTw4A · 갑툭튀(이미지·오디오 준비) https://youtu.be/d5Y0CVzHJUY
- 이미지 버튼 업로드 https://youtu.be/CnCSgx6uDpU · Blender 학습 채널 소개 https://youtu.be/xc2yLc044pY
- ✔ 무료 모델 https://youtu.be/2xPTsDfydac · 저작권 https://youtu.be/EVJPKS8OCWU https://youtu.be/fwzDpV7KkgE
- 장신구·옷·지형 영상은 reference.md
- 공식(2026-12-22 확인): https://create.roblox.com/docs/parts/solid-modeling · https://create.roblox.com/docs/art/modeling/3d-importer · https://create.roblox.com/docs/art/modeling/specifications · https://create.roblox.com/docs/audio/assets
