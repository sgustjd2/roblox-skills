---
name: roblox-pbr-materials
description: "로블록스 사실적인 재질·PBR 텍스처: 벽·바닥 커스텀 재질, SurfaceAppearance, MaterialVariant, MaterialService, 재질 관리자, 노멀·러프니스·메탈니스 맵, 해상도, StudsPerTile, 색 바꾸기, 투명 잎, 발광. PBR, texture map, normal OpenGL, override, tiling"
---
# 로블록스 PBR 재질

## 언제 쓰나
파트나 메시의 표면을 사실적으로 만들거나, 텍스처가 번들거림·늘어짐·색 고정·안 보임 문제를 일으킬 때.
관련: `roblox-interior-building`(방 구조·소품), `roblox-3d-assets`(이미지 업로드, Decal, 메시 임포트), `roblox-atmosphere-audio`(반사와 요철은 조명이 있어야 보인다).

## 먼저 고르기
| 대상 | 쓸 것 | 이유 |
|---|---|---|
| 벽, 바닥, 상자 등 Part·Union·지형에 반복 | `MaterialVariant` (MaterialService) | UV 작업 없이 타일링. 물리 속성도 지정 |
| UV가 있는 특정 MeshPart 소품 | `SurfaceAppearance` (MeshPart 하위) | 그 메시 전용 텍스처 |
| 한 면에 색 그림만 반복 | `Texture` | 요철과 반사 없음. 가장 단순 |
| 얼룩, 포스터 한 장 | `Decal` | 늘려 붙임 |

기본 재질(`WoodPlanks`, `Concrete` 등)로 충분하면 만들지 않는다. 업로드, 검수, 메모리 비용이 없다.

## 텍스처 맵
| 맵 | 내용 | 주의 |
|---|---|---|
| Color (Albedo, BaseColor) | 색만. 그림자를 구워 넣지 않는다 | RGB, 투명도는 알파 채널 |
| Normal | 요철 착시. 실제 형상은 그대로 | **OpenGL(GL) 형식, 탄젠트 공간만 지원** |
| Roughness | 흰색 = 무광, 검정 = 유광 | 8비트 회색조 |
| Metalness | 거의 0 또는 1 | 나무, 돌, 천은 비워 둔다 |
| Emissive Mask | 빛나는 부분 | `EmissiveTint`, `EmissiveStrength`와 함께 사용 |

Displacement/Height, AO, Bump, Preview 파일은 넣을 칸이 없다. Roughness 칸에 넣지 않는다.

### 해상도
- 업로드 형식은 png, jpg, tga, bmp. 일반 텍스처는 최대 4096×4096. 정사각형을 쓴다.
- 공식 권장: 5×5 stud 물체는 256, 10×10은 512, 20×20은 1024. 텍스처 명세의 UV 항목에는 맵 최대 1024×1024라고도 적혀 있어 문서끼리 어긋난다. 1024를 기본으로 두고 부족할 때만 올린다.
- 기본 재질은 8×8 stud에 1024 밀도다. 새 재질의 밀도를 비슷하게 맞추면 섞어 써도 어색하지 않다.
- jpg는 용량이 작다. 알파가 필요하면 png나 tga를 쓴다.

### 구하기와 권리
영상에 나온 곳: ambientCG(CC0), TextureCan(CC0 표기), textures.com과 Fab/Quixel(각자 약관). 받기 전에 **그 자산의 라이선스**에서 상업 이용과 Roblox 업로드가 되는지 확인하고 URL과 날짜를 기록한다. Creator Store 재질 팩도 폴더 안 스크립트를 확인한다.

## 작업 순서

### A. MaterialVariant (벽·바닥)
1. Material Manager를 연다(구 리본은 Home/Model 탭 버튼). 상속할 기본 재질을 고르고 `Create Material Variant`. 고르지 않으면 Plastic이다.
2. **먼저 이름을 정한다**(예: `AgedPlanks`). 파트는 이름 문자열로 참조하므로 적용 후 이름을 바꾸면 다시 적용해야 한다. 같은 기본 재질 안에서 이름이 겹치지 않게 한다.
3. Color, Normal(파일명 `NormalGL` 또는 `opengl`), Roughness를 Import한다. 금속일 때만 Metalness를 넣는다.
4. `StudsPerTile`을 맞춘다. 화면에서 본 기본값은 10이다. 판자나 벽돌 한 장의 실제 크기를 캐릭터와 비교해 정한다. 줄이면 무늬가 작아진다.
5. 반복이 눈에 띄면 `Pattern`(`MaterialPattern`)을 `Organic`으로 바꾼다. 벽돌, 판자처럼 줄이 맞아야 하는 것은 `Regular`(보강).
6. 파트를 선택하고 `Apply to Selected Parts`, 또는 파트의 `MaterialVariant` 속성에 이름을 넣는다.
7. **Set as Override**는 그 기본 재질을 쓰는 맵 전체와 지형을 바꾼다. 전역 교체가 목적일 때만 켠다. 지형의 윗면·옆면·아랫면을 다르게 하려면 Override를 켜고 Terrain Details를 만든다.
8. 발소리, 마찰은 Physics 항목이나 기본 재질로 정해진다. 얼음 재질을 바탕으로 바닥을 만들지 않는다.

### B. SurfaceAppearance (메시 소품)
1. 메시는 한 벌의 UV를 0~1 범위 안에 펴고, 재질은 메시마다 하나로 둔다. UV가 엉키면 구의 꼭대기처럼 무늬가 몰린다. 상자형은 Blender의 Smart UV Project로 시작하고, 마주 보는 면은 UV를 겹쳐 해상도를 아낀다.
2. Import 3D로 넣고 크기와 앵커를 확인한다(`roblox-3d-assets`).
3. MeshPart 하위에 `SurfaceAppearance`를 추가하고 맵을 넣는다. Part와 Union에는 쓸 수 없다.
4. 색은 `SurfaceAppearance.Color`로 바꾼다. ColorMap이 불투명하면 `MeshPart.Color`를 바꿔도 변화가 없다.

| AlphaMode | 투명 부분 | 용도 |
|---|---|---|
| `Overlay`(기본) | `MeshPart.Color`가 비친다 | 일반, 부분 색 변경 |
| `Transparency` | 뚫린다 | 잎, 레이스, 철망. 딱딱한 경계는 `MeshPart.Transparency=0`, 반투명은 0.02 이상 |
| `TintMask` | 알파만큼 색이 입혀진다 | 일부만 염색 |
| `Opaque` | 알파 무시 | 확인일 기준 베타 기능 |

### C. 색을 바꿀 수 있는 재질
ColorMap의 채도를 0으로 내리고 가장 밝은 부분이 흰색에 가깝도록 밝기를 올려 별도 파일로 저장한다. 이 맵을 쓴 MaterialVariant는 파트 `Color`가 그대로 드러난다. 한 텍스처로 여러 색을 만들 수 있어 업로드와 메모리가 준다. 갈색 원본에 파트 색을 곱하면 탁해진다.

## 코드 패턴
맵 속성(`ColorMap`, `NormalMap` 등)은 플러그인 권한이라 게임 스크립트로 바꿀 수 없다. 편집 시점에 재질을 만들어 두고, 실행 중에는 어떤 재질을 쓸지만 바꾼다.

### 재질 적용 — `src/server` ModuleScript
```lua
local MaterialService = game:GetService("MaterialService")

local function applyVariant(part: BasePart, base: Enum.Material, variantName: string)
	part.Material = base -- 기본 재질이 variant의 BaseMaterial과 같아야 한다
	if MaterialService:GetMaterialVariant(base, variantName) then
		part.MaterialVariant = variantName
	else
		part.MaterialVariant = ""
		warn(`MaterialVariant 없음: {base.Name}/{variantName}`)
	end
end
return applyVariant
```

### 맵 전체 재질 교체 — `src/server` Script
```lua
local MaterialService = game:GetService("MaterialService")
MaterialService:SetBaseMaterialOverride(Enum.Material.WoodPlanks, "AgedPlanks")
-- 해제: MaterialService:SetBaseMaterialOverride(Enum.Material.WoodPlanks, "") (Studio에서 실행 미확인)
```

### 메시 색·발광 바꾸기
`SurfaceAppearance.Color`, `EmissiveTint`, `EmissiveStrength`는 실행 중에도 쓸 수 있다(속성 표에 플러그인 제한 없음).
```lua
local sa = meshPart:FindFirstChildOfClass("SurfaceAppearance")
if sa then
	sa.EmissiveTint = Color3.fromRGB(255, 221, 161)
	sa.EmissiveStrength = 2 -- EmissiveMask가 있어야 보인다. 주변을 비추려면 PointLight를 따로 둔다
end
```

### Rojo로 재질 관리
현재 `default.project.json`에는 MaterialService 매핑이 없다. 쓰기로 정하면 트리에 아래를 추가하고 재질마다 파일을 하나 둔다. Rojo 7.8.0 `rojo build`로 MaterialVariant가 생성되는 것까지 확인했다(Studio 실시간 동기화는 미확인).
```json
"MaterialService": { "$className": "MaterialService", "$path": "src/materials" }
```
`src/materials/AgedPlanks.model.json` (숫자는 본인이 업로드한 이미지 ID로 교체)
```json
{
  "className": "MaterialVariant",
  "properties": {
    "BaseMaterial": "WoodPlanks",
    "ColorMap": "rbxassetid://1",
    "NormalMap": "rbxassetid://2",
    "RoughnessMap": "rbxassetid://3",
    "StudsPerTile": 8,
    "MaterialPattern": "Regular"
  }
}
```

## 함정·자주 나는 오류
- **DirectX 노멀을 넣음**: 세 영상이 "차이 없다, 아무거나"라고 하거나 DX를 골랐지만 공식 문서는 OpenGL만 지원한다. DX는 Y(초록) 방향이 반대라 파인 곳이 튀어나와 보인다. GL 파일이 없으면 편집기에서 초록 채널을 반전한다.
- 텍스처가 안 보임: 검수 중이거나 다른 계정·그룹 소유라 권한이 없는 이미지다. 그룹 게임이면 그룹 소유로 업로드한다.
- 다른 플레이스로 복사하니 기본 재질로 보임: MaterialService 안의 variant를 함께 옮기지 않았다.
- 온통 젖은 플라스틱 같음: Roughness 누락이나 Metalness 오용. 비스듬한 반사가 강하면 Roughness를 0.1쯤 올린다.
- 요철이 안 느껴짐: 노멀은 빛이 비스듬히 닿아야 보인다. 정면광과 낮은 품질에서 판단하지 않는다.
- 녹 같은 강한 재질 하나로 화면을 채움: 반복이 드러난다. 다른 재질을 섞고 얼룩 데칼로 깬다.
- 4K, 8K 원본을 그대로 올림: 가져오기 실패나 메모리 낭비가 생긴다.

## 영상 방식과 현재 방식 차이
| 영상 방식 | 현재 방식 |
|---|---|
| 노멀 DX/GL 아무거나 | GL만 |
| 메시 삼각형 최대 10,000 | 20,000 (`roblox-3d-assets`) |
| Asset Manager의 Bulk Import, obj 권장 | Import 3D, fbx/gltf/obj |
| Blender 내보내기 Scale 0.01 고정 | 가져오기 창의 Scale Unit과 File Dimensions를 보고 맞춘다 |
| MaterialService 베타(2022), 속성창 직접 입력 | 정식 기능. Material Manager에서 만든다 |
| Override는 쓸모없음 | 맵 전체 교체와 지형에는 유용하다. 범위만 주의 |
| 맵 4종 | Emissive Mask 추가 |

## 검증 (Studio Play)
- 노멀 방향: 파트를 놓고 `Lighting.ClockTime`을 바꿔 가며 줄눈이 들어가 보이는지 확인한다. 튀어나와 보이면 DX다.
- 캐릭터를 세워 판자, 벽돌의 크기가 맞는지, 긴 벽에서 반복이 눈에 띄는지 본다.
- Output에 이미지 권한 오류와 `MaterialVariant 없음` 경고가 없다.
- 그래픽 품질 1과 모바일 에뮬레이터에서도 단서 글자와 통로가 구분된다.
- Developer Console(F9) > Memory의 텍스처 항목을 적용 전후로 비교한다.

## 출처 (✔ = 화면 확인)
- ✔ Paul1Rb, SurfaceAppearance와 PBR https://youtu.be/Fsj-y9NHOgo
- ✔ sophwan, MaterialService와 SurfaceAppearance https://youtu.be/IVdWTHtT1iw
- ✔ slushballs, PBR 텍스처 넣기 https://youtu.be/Fx73fjLEKak
- ✔ roxas, MaterialVariant 심화 https://youtu.be/ocHkqVmStnA
- ✔ Templates, PBR 모델 임포트 https://youtu.be/q9zScEsDsIc
- 보조: ✔ 팝키아(재질 팩) https://youtu.be/3jc6I8By3cA · ✔ Ice Guy(재질 반복) https://youtu.be/7kqghm8oqa8
- 공식(2026-12-22 확인): https://create.roblox.com/docs/parts/materials · https://create.roblox.com/docs/art/modeling/surface-appearance · https://create.roblox.com/docs/art/modeling/texture-specifications · https://create.roblox.com/docs/reference/engine/classes/SurfaceAppearance · https://create.roblox.com/docs/reference/engine/classes/MaterialVariant · https://create.roblox.com/docs/reference/engine/classes/MaterialService
