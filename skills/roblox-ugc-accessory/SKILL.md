---
name: roblox-ugc-accessory
description: "로블록스 마켓플레이스에 팔 UGC 리지드 액세서리(모자·머리핀·어깨)를 만들고 등록할 때: 크기 한도, 부착점, Accessory Fitting Tool, UGC Validation, 썸네일, 업로드비, 선납금, 가격. UGC, rigid accessory, HatAttachment, publishing advance"
---
# UGC 리지드 액세서리 제작·등록

## 언제 쓰나
아바타 상점에 팔 액세서리를 만들고 등록할 때. 모델링·UV·내보내기 조작은 `roblox-blender-props`, 게임 안에서만 쓰는 장신구는 `roblox-3d-assets`, 게임 안 판매는 `roblox-monetization`. 옷처럼 몸에 맞춰 늘어나는 레이어드 의류는 범위 밖이다.

**업로드·판매 게시는 로벅스를 쓰고 공개되는 작업이다. 파일 준비와 검사까지만 하고, 제출 버튼은 사용자가 금액을 보고 직접 누른다.** 계정 인증·멤버십·비밀번호도 사용자가 처리한다.

## 규격 (공식, 2026-12-22 확인)
- 메시 1개, 4,000 삼각형 이하, 닫힌 메시, 본·스킨 데이터 없음.
- 텍스처: `TextureID` 최대 2048px. `SurfaceAppearance`는 ColorMap 1024, Normal/Metalness/Roughness 256px. 두 방식을 동시에 쓰지 않는다. 텍스처는 완전 불투명(알파 255), `AlphaMode=Overlay`.
- MeshPart: `Material=Plastic`, `Transparency=0`, 정점 색 흰색. Accessory 안에 스크립트나 다른 파트 금지.
- 크기 한도는 **부착점을 중심으로 한 상자**(가로×높이×깊이, 스터드)다. 전체 크기만 맞고 한쪽으로 치우치면 넘을 수 있다.

| 종류 | 부착점 | Classic | Normal | Slender |
|---|---|---|---|---|
| Hat | `HatAttachment` | 3×4×3 | 1.87×2.5×1.87 | 1.78×2.5×1.78 |
| Face | `FaceFrontAttachment`, `FaceCenterAttachment` | 3×2×2 | 1.87×1.25×1.25 | 1.78×1.25×1.18 |
| Neck | `NeckAttachment` | 3×3×2 | 2.95×3.68×2.16 | 2.59×3.39×1.92 |
| Shoulder | `Right/LeftShoulderAttachment` | 3×3×3 | 2.67×4.40×3.09 | 2.37×3.96×2.75 |
| Shoulder | `Right/LeftCollarAttachment` | 3×3×3 | 2.95×3.68×3.24 | 2.59×3.39×2.88 |
| Front | `BodyFrontAttachment` | 3×3×3 | 2.95×3.68×3.24 | 2.59×3.39×2.88 |

Hair, Back, Waist, `NeckAttachment` 어깨는 중심이 치우친 상자라 [공식 표](https://create.roblox.com/docs/avatar/rigid-accessories/specifications)를 직접 본다.
- 어깨: `ShoulderAttachment`는 **팔과 함께 움직이고**, `CollarAttachment`는 움직이지 않는다. 어깨에 앉은 캐릭터는 Collar 쪽이 덜 흔들린다.
- 분류: 목 위에 보이는 비헤어 소품은 Hat 또는 Face, 어깨에만 얹히면 Shoulder. 잘못된 분류는 정책 위반이다.

## 작업 순서
### 1. 기획
원본 디자인만 쓴다. 브랜드·게임·캐릭터 IP, 기존 상품과 지나치게 비슷한 것(색만 다른 변형이 해당하는지는 문서에 명시 없음, 미확인), 과한 글자, 아바타나 화면을 크게 가리는 것, 정치·종교·폭력 소재는 피한다. 인터넷 그림(Pinterest 등)을 그대로 오려 쓰는 영상 방식은 권리가 없으면 따르지 않는다.

### 2. 모델링
Rig를 원점에 놓고 `Export Selection` → Blender에서 옆에 두고 맞춘다. Mirror로 반만 만들고, 관통한 부분은 겉으로 튀어나오지 않게 한다. 모디파이어 적용 → `Ctrl+J`로 메시 1개 → UV 1세트 → 텍스처 1장으로 굽기. 단색 팔레트만 쓴 텍스처는 품질 점수(텍스처 복잡도)가 낮게 나올 수 있어 음영·무늬를 굽는 편이 낫다. 점수만으로 게시가 막히지는 않는다.

### 3. 가져오기
FBX는 `FBX Unit Scale`로 내보낸 것, 아니면 GLB. Import 미리보기에서 스터드 크기를 확인한다. GLB는 Model이 한 겹 더 있으니 **안쪽 MeshPart**를 고른다. 이미지 검수가 끝나기 전에는 업로드 검사가 실패할 수 있다.

### 4. Accessory Fitting Tool (Avatar 탭 > `Accessory`)
1. Part 칸에 MeshPart 선택 → Next.
2. `Accessory` 선택, 종류(Hat 등) 선택, 체형(Classic / Proportions Normal / Slender)은 **만들 때 기준으로 삼은 것** 하나 → Next.
3. Move/Scale/Rotate로 맞춘다. 상자가 빨간색이면 크기나 위치 초과. 뷰포트 마네킹보다 왼쪽 **미리보기 창**이 정확하다. 스냅을 끄면 미세 조정이 쉽다.
4. Avatars에서 여러 몸(블록형, 여성형, 큰 체형), Animations에서 달리기·점프, 흔한 헤어를 함께 확인.
5. `Generate MeshPart Accessory`. 부착점 이름과 `AccessoryType`은 도구가 넣는다. 부착점을 외부 툴에서 만들어 가져오는 것은 리지드 액세서리에서 지원되지 않는다.

### 5. 무료 사전 검사
- 생성된 Accessory를 Rig 밑으로 끌어 착용 확인, 아래 명령줄 코드로 규격 확인.
- File > Beta Features > `Visualizing UGC Validation` 켜고 재시작 → 도구 모음 사용자 탭에 `UGC Validation` 추가 → Accessory 선택 → Run validation. 돈을 내기 전에 오류와 품질 점수를 볼 수 있다.
- 썸네일은 **업로드 전에** 만든다. Roblox Resources의 `UGC Custom Thumbnail Tool`(플러그인, 제작자 확인 후 설치)로 Accessory 선택 → 각도 → Accept.

### 6. 업로드 → 심사 → 게시 (사용자가 직접)
1. Accessory 우클릭 > `Save to Roblox` > Submit As `Avatar Asset` > Asset type 선택 → 검사 통과 → 제목·설명·Creator(개인/그룹) → Submit(업로드비).
2. 심사는 최대 24시간. 통과하면 `Ready To Sell`.
3. Creator Dashboard > Creations > Avatar Items > Manage Item에서 가격·판매 위치를 정하고 `Publish Item`(선납금).
4. 가격은 두 칸이다. `Amount Above Price Floor`(최저가에 더할 금액)와 `Do Not Price Below`(이 밑으로 안 내려감). 최저가는 수요에 따라 변한다.
- 올린 뒤 고치기: `Save to Roblox` > `Update an existing asset` + 자산 ID. 업로드비를 다시 내고 다시 심사받는다. 게시 뒤에는 맞음새·메시·썸네일 수정만 되고 디자인을 바꿀 수 없다.

## 비용과 정산
| 항목 | 내용 (2026-12-22 확인) |
|---|---|
| 업로드 자격 | 정부 신분증 확인 또는 확인된 부모 계정 연결 |
| 게시 자격 | 위 + 2단계 인증 + Roblox Plus 또는 Premium 1000/2200. **판매를 유지하는 동안 계속 필요** |
| 업로드비 | 제출마다 80 로벅스. 발광 마스크 사용 시 500. 거절돼도 보통 환불 없음 |
| 선납금 | 종류별. 현재 값은 로그인 후 [가격표](https://create.roblox.com/dashboard/creations/pricing). 팔려야만 돌려받는다 |
| 몫 | 상점 판매는 최저가에서 30%, 최저가의 1.5배 41%, 2배 50%, 3배 62%, 6배 이상 70%. 게임 안 판매는 30%(게임 소유자 40%) |
| 지급 | 판매 수익은 30일 보류. 선납금 환급은 하루 한 번, 보류 없음 |

- 참고: 2026-09 영상 화면의 가격표에서 발광 상품 선납금은 Hat 7,500, Shoulder 5,000이고 "일반의 5배"라고 적혀 있다. 역산하면 일반은 Hat 1,500, Shoulder 1,000. **현재 값인지 미확인**이고, 정책 문서에는 선납금이 10~2,500으로 적혀 있어 발광 값과 맞지 않는다. 결제 전 가격표를 본다.
- 손익 어림: 최저가 P에 팔면 환급 0.3P + 수익 0.3P. 선납금 1,500, P=70이면 환급 완료까지 약 72개, 낸 돈만큼 들어오는 시점은 (1,500+80)/42 ≈ 38개. 가격을 올렸을 때의 환급 비율은 문서에 예시가 없어 미확인.
- 한정판은 별도 규칙이다. 무료 한정판은 개수당 수수료가 들고 환급되지 않는다.

## 코드 패턴: Accessory 규격 확인
Studio 명령줄(Command Bar)에 붙여 넣는다. Accessory를 선택한 상태에서 실행한다. 게임에 넣는 스크립트가 아니라 Rojo `src/`에 두지 않는다. (직접 작성, Studio 실행은 미확인. 최종 판정은 UGC Validation)
```lua
local LIMIT = Vector3.new(3, 3, 3) -- 위 표에서 종류와 체형에 맞는 값
local acc = game:GetService("Selection"):Get()[1]
assert(acc and acc:IsA("Accessory"), "Accessory를 선택하세요")
local handle = acc:FindFirstChild("Handle")
assert(handle and handle:IsA("MeshPart"), "Handle MeshPart 없음 (Legacy로 생성했을 수 있음)")
local att = handle:FindFirstChildWhichIsA("Attachment")
assert(att, "부착점 없음")

local reach = Vector3.zero
for _, x in { -0.5, 0.5 } do
	for _, y in { -0.5, 0.5 } do
		for _, z in { -0.5, 0.5 } do
			local p = att.CFrame:PointToObjectSpace(handle.Size * Vector3.new(x, y, z))
			reach = reach:Max(p:Abs())
		end
	end
end
local function check(ok, label) print(ok and "[OK]" or "[확인 필요]", label) end
check(reach.X <= LIMIT.X / 2 and reach.Y <= LIMIT.Y / 2 and reach.Z <= LIMIT.Z / 2,
	`부착점 {att.Name}에서 최대 거리 {reach} / 한도 {LIMIT / 2}`)
check(handle.Material == Enum.Material.Plastic and handle.Transparency == 0, "Plastic, 불투명")
local sa = handle:FindFirstChildWhichIsA("SurfaceAppearance")
check((handle.TextureID ~= "") ~= (sa ~= nil), "TextureID와 SurfaceAppearance 중 하나만")
check(not sa or sa.AlphaMode == Enum.AlphaMode.Overlay, "AlphaMode Overlay")
for _, d in acc:GetDescendants() do
	check(not (d:IsA("LuaSourceContainer") or (d:IsA("BasePart") and d ~= handle)), d:GetFullName())
end
```
상자 모서리로 계산하므로 기울인 액세서리는 실제보다 크게 나올 수 있다. 중심이 치우친 종류(Hair, Back, Waist)에는 맞지 않는다.

## 함정·자주 나는 오류
| 메시지·증상 | 해결 |
|---|---|
| size larger than the maximum | 크기뿐 아니라 부착점에서의 치우침 확인 |
| Mesh data is not centered | 떨어진 점·면 제거 후 3D Importer로 다시 가져오기 |
| skinning data not supported | 아마추어 빼고 내보내기 |
| TextureID and SurfaceAppearance both defined | 하나 비우기 |
| Texture is not fully opaque | 알파 없는 PNG로 저장 |
| Invalid vertex color | Blender Color Attribute 삭제 |
| Asset type 메뉴가 안 보임 | 신분증 확인 등 계정 자격 |
| 상점 썸네일이 뒤를 보임 | 썸네일 도구로 각도 지정 또는 Blender에서 180° 회전 |

발광 아이템(후광 등): `SurfaceAppearance`의 `EmissiveMaskContent`에 흑백 이미지(흰색이 가장 밝음), `EmissiveStrength` 0~40, 색은 `EmissiveTint`. 업로드비와 선납금이 크게 오르므로 먼저 팔릴 근거를 본다.

## 영상 방식과 현재 방식 차이
| 영상 | 현재 |
|---|---|
| `Generate Legacy Accessory`를 고르라 (2024, 2025-06) | `Generate MeshPart Accessory` (공식 문서, 2026-09 영상 화면) |
| 업로드비 750 (2024~2026-01) | 80, 발광 500 |
| Premium 필수 | Roblox Plus 또는 Premium 1000/2200 |
| 외부 `Asset Creator` 플러그인으로 변환 | 내장 Accessory Fitting Tool |
| OBJ, Scale .01 | FBX Unit Scale 또는 GLB |
| MeshPart 여러 개·평면 한 장 | 메시 1개, 두께 있는 닫힌 메시 |

## 검증
- UGC Validation 오류 0, 명령줄 검사 모두 OK.
- Play에서 Accessory를 입힌 Rig나 내 캐릭터로 걷기·점프·앉기, 세 체형, R15 블록형에서 뜨거나 파묻히지 않는지.
- 제출 창의 썸네일, 종류, Creator, 금액이 맞는지 사용자에게 확인받는다.

## 출처 (✔ = 화면 확인)
- ✔ Roblox Creators https://youtu.be/Eed29gV0hLA · ✔ MixiiDev(발광, 2026-09) https://youtu.be/KEJSK6RcOrA
- ✔ 팝키아(자막 없음, 화면만) https://youtu.be/9CUUgsKAZUc · Uhm_Ashton https://youtu.be/3jmP_qRG6gU
- xalix https://youtu.be/Ft0jXFgyZOU · Bluesteel https://youtu.be/dCdbjOV7ksw
- 공식(2026-12-22 확인): https://create.roblox.com/docs/avatar/rigid-accessories/specifications · https://create.roblox.com/docs/avatar/accessory-fitting-tool · https://create.roblox.com/docs/marketplace/publish-to-marketplace · https://create.roblox.com/docs/marketplace/marketplace-fees-and-commissions · https://create.roblox.com/docs/marketplace/marketplace-policy · https://create.roblox.com/docs/marketplace/custom-thumbnails
- 공식 검사 항목(문서 저장소 원문으로 확인): https://github.com/Roblox/creator-docs/blob/main/content/en-us/marketplace/validation-system.md
