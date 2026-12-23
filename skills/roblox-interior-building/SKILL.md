---
name: roblox-interior-building
description: "로블록스 방·실내·복도 짓기: 비율, 벽·문·창문 치수, 그리드 스냅, 모듈 반복, 몰딩 디테일, 소품 배치, 시선 차단, 가짜 그림자, 초보 빌더 실수 점검. interior, room, building, snap increment, modular kit, trim, prop placement, sightline, fake ambient occlusion"
---
# 로블록스 실내·방 짓기

## 언제 쓰나
방, 복도, 창고 같은 실내의 구조와 소품을 만들거나 "밋밋하다, 비율이 이상하다"를 고칠 때.
관련: `roblox-pbr-materials`(재질·텍스처), `roblox-3d-assets`(Union, 데칼, 메시, 무료 모델 점검), `roblox-atmosphere-audio`(조명값), `roblox-studio-basics`(조작·단축키), `roblox-story-horror`(공포 연출).

## 작업 순서

### 1. 참고 자료와 크기 기준
1. 실제 공간 사진을 모으고 복잡한 물건은 기본 도형으로 나눠 본다. 기둥은 상자와 쐐기 몇 개로 줄어든다.
2. 바닥에 캐릭터 리그(Rig Builder)를 세워 두고 문, 책상, 선반 크기를 그 옆에서 정한다.
3. 1 stud = 0.28m. 아래는 시작값이며 리그와 Play로 조정한다.

| 요소 | 시작값(stud) | 근거 |
|---|---|---|
| 통로·출입구 폭 | 10 이상(두 명이 지나감) | 공식 그레이박스 문서 |
| 못 넘어가게 할 벽 높이 | 10 이상(기본 점프 약 5) | 공식 그레이박스 문서 |
| 연출용 좁은 문 | 폭 4 | Kaiwala 영상의 예. 동시 이동에는 좁음 |
| 벽 두께 | 1. 빠르면 1도 뚫리므로 이탈하면 안 되는 곳은 뒤에 두꺼운 투명 충돌벽 | Kaiwala 영상 |

### 2. 그레이박스를 그리드 위에 짓기
Model 탭의 Move/Rotate 스냅을 켠 상태로 둔다. 스냅을 끄고 눈으로 맞추지 않는다.

| 단계 | Move 스냅 |
|---|---|
| 방·벽·복도 | 1 (모듈식이면 5 또는 7.5) |
| 계단·문 배치 | 0.5 |
| 몰딩·문틀 | 0.1 |
| 90° 회전 후 반 칸 어긋남 보정 | 0.05, 맞춘 뒤 원래 값으로 복귀 |

- 원칙은 "그 물건에 맞는 가장 큰 단위"다. 0.05보다 작은 단위는 피한다.
- 복도 길이는 문을 넣기 전에 나눠 본다. `길이 = 문폭 × 개수 + 간격 × (개수 − 1) + 양끝 여백 × 2`. 예: 문 4 × 3, 간격 6, 여백 2이면 28. 29 같은 소수(prime)나 27.987 같은 값은 나중에 나눌 수 없다.
- 계단은 한 세트를 복제해 붙인다. 한 단이 가로 1, 세로 0.5이고 다섯 단이면 복제 간격은 가로 5, 세로 2.5다.
- 창·문 구멍은 벽 파트를 위, 아래, 좌, 우로 나눠 만든다. 통행용 구멍에 Union을 쓰지 않는 이유는 `roblox-3d-assets`에 있다.
- 충돌벽은 플레이 공간과 겹치지 않는 벽 바깥에 두고 `Bounds` 폴더에 모은다(보강). 영상은 이름을 `AAA bound`로 통일해 한 번에 선택한다. 작업 중에는 500 stud 옮겨 두었다가 같은 값으로 되돌린다. 되돌리지 않고 게시하지 않도록 아래 점검 코드를 돌린다.

### 3. 모듈로 반복
- 벽, 모서리, 문틀, 창문 벽을 한 세트로 만든다. 길이는 기준 단위의 배수, 피벗은 모두 같은 위치(앞쪽 아래 모서리)로 통일한다. 기본 중앙 피벗은 회전할 때 어긋난다.
- 여러 메시를 함께 선택하면 피벗이 평균이 되어 정렬이 깨진다. 하나씩 붙이고 확인한다.
- 반복하는 모듈은 Package로 만들면 한 번에 고칠 수 있다(보강).
- 휘어진 벽이나 난간은 피벗을 끝 모서리로 옮긴 뒤(Model > Edit Pivot) 복제와 회전을 반복한다. Archimedes 플러그인이 같은 일을 자동으로 한다. 플러그인은 제작자를 확인하고 설치한다.

### 4. 평면에 깊이 주기
1. 문틀, 걸레받이, 천장 몰딩을 벽보다 0.1 정도 튀어나오게 한다. 창살과 판자는 0.1 정도 들어가게 한다. 흑백으로 봐도 윤곽이 읽혀야 한다.
2. 문 하나도 판, 틀, 창, 손잡이, 문턱으로 나눈다. 두께와 깊이를 서로 다르게 한다.
3. 겹친 면이 깜빡이면(Z-fighting) 한쪽을 0.05~0.1 옮긴다.
4. 천장과 바닥을 비워 두지 않는다. 보, 배관, 전선, 러그, 얼룩 데칼을 넣는다.
5. 색은 주색 1~2개와 강조색 1개로 정하고 같은 값을 재사용한다. 사실적인 방은 채도와 밝기를 낮춘다.

### 5. 소품 배치
- 큰 가구 → 중간 소품 → 책상 위 작은 물건 순서로 놓는다. 선반을 빈 채로 두지 않는다.
- 상자, 통, 바구니처럼 여러 방에서 쓸 소품을 몇 종만 만들고 회전과 크기를 조금씩 바꾼다. 종류를 무작정 늘리면 지저분하고 느려진다.
- 같은 재질이 화면을 채우면 일부 기둥이나 벽의 재질을 바꾼다.
- 입구에서 방 전체가 보이지 않게 벽, 선반, 상자 더미로 시선을 끊는다. 단, 통로 폭과 필수 단서의 발견 가능성은 유지한다(보강).
- 방마다 시선이 먼저 갈 곳을 하나 정한다. 입구에서 플레이어 눈높이로 보고 확인한다.
- Toolbox 가구는 필요한 메시만 남기고 나머지와 모든 스크립트를 지운다. 점검 절차는 `roblox-3d-assets`.

### 6. 빛의 방향과 가짜 그림자
1. 창문이나 천장 구멍 등 빛이 들어올 곳을 먼저 정한다. 가구 일부만 빛을 받게 해 명암을 만든다. 어두운 구석에는 개구부나 등을 더한다.
2. 등기구 모델의 방향과 실제 `SurfaceLight.Face`를 맞춘다.
3. 가구 밑이 떠 보이면 흐린 그림자 데칼을 깐다.
   - 두께 0.05의 투명 파트를 물체 아래에 두고 `Decal.Face=Top`.
   - 이미지는 **흰색** 흐린 사각형이나 원, 투명 PNG. 흰색이어야 `Color3`로 색을 바꿀 수 있다.
   - 영상 화면의 값: Color3 (33,33,30), 떨어진 선반 아래는 Transparency 0.75. 물체가 바닥에서 멀수록 더 투명하게 한다.
   - 빛 반대쪽으로 조금 밀어 놓는다. 벽 모서리에도 약하게 넣는다.
4. 데칼끼리 겹쳐 깜빡이면 `SurfaceGui` + `ImageLabel`로 바꾸고 `ZOffset`을 올린다.
5. 고정된 가구에만 쓴다. 움직이는 물체에는 그림자가 남는다. 투명 면이 많아지므로 큰 가구부터 넣고 멈춘다(보강).

## 코드 패턴

### 실내 점검 (Studio Command Bar, 편집 모드, 읽기만 함)
방 Model이나 Folder를 선택하고 실행한다.
```lua
local GRID = 0.05
local function offGrid(v)
	return math.abs(v / GRID - math.round(v / GRID)) > 0.01
end
for _, root in game:GetService("Selection"):Get() do
	for _, p in root:GetDescendants() do
		if p:IsA("LuaSourceContainer") then
			warn("스크립트 확인:", p:GetFullName())
		elseif p:IsA("BasePart") then
			if not p.Anchored then warn("Anchored 꺼짐:", p:GetFullName()) end
			if p:IsA("Part") and (offGrid(p.Size.X) or offGrid(p.Size.Y) or offGrid(p.Size.Z)) then
				warn("그리드 밖 크기:", p:GetFullName(), p.Size)
			end
			if p.Transparency >= 1 and p.CanCollide then
				warn("투명 충돌벽:", p:GetFullName(), p.Position)
			end
			if math.abs(p.Position.Y) > 400 then warn("멀리 치워 둔 파트:", p:GetFullName()) end
		end
	end
end
```
"투명 충돌벽"은 목록이지 오류가 아니다. 의도하지 않은 것만 고친다. 고도가 400 stud를 넘는 맵은 마지막 기준값을 바꾼다.

### 소품 흐트러뜨리기 (Command Bar, 선택한 소품 Model, Ctrl+Z 가능)
```lua
local History = game:GetService("ChangeHistoryService")
local id = History:TryBeginRecording("JitterProps")
if id then
	local rng = Random.new(1)
	for _, m in game:GetService("Selection"):Get() do
		if m:IsA("Model") then
			m:PivotTo(m:GetPivot() * CFrame.Angles(0, math.rad(rng:NextNumber(-8, 8)), 0))
		end
	end
	History:FinishRecording(id, Enum.FinishRecordingOperation.Commit)
end
```
크기는 바꾸지 않는다. 피벗이 바닥에 없으면 크기 변경 때 떠 버린다. 퍼즐 상호작용 대상은 선택에서 뺀다.

### 접지 그림자 — `src/server` ModuleScript
```lua
local function contactShadow(parent: Instance, topCenter: Vector3, size: Vector2, image: string, transparency: number)
	local plate = Instance.new("Part")
	plate.Name = "ContactShadow"
	plate.Anchored = true
	plate.CanCollide, plate.CanTouch, plate.CanQuery = false, false, false
	plate.CastShadow = false
	plate.Transparency = 1
	plate.Size = Vector3.new(size.X, 0.05, size.Y)
	plate.Position = topCenter -- 윗면이 바닥보다 0.025 높다
	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Top
	decal.Texture = image -- 업로드한 흰색 블러 이미지
	decal.Color3 = Color3.fromRGB(33, 33, 30)
	decal.Transparency = transparency
	decal.Parent = plate
	plate.Parent = parent
	return plate
end
return contactShadow
```

## 함정·자주 나는 오류
- **스냅을 끄고 지음**: 간격이 미세하게 달라지고 재작업 때 다시 맞출 수 없다. 원점에서 멀수록, 회전을 거듭할수록 부동소수점 틈도 커진다.
- 얇은 벽을 빠르게 통과한다. 두꺼운 투명 충돌벽을 뒤에 둔다.
- 그림자 파트의 `CanCollide`를 켜 둠: 영상 화면에서도 켜져 있었다. 걸림과 클릭 방해가 생기니 끈다.
- 유리(`Glass`) 뒤의 다른 투명 물체가 안 보일 수 있다. 영상은 반투명 Metal로 대체했다.
- 쇠창살 구멍을 PBR 데칼로 그리면 평평해 보인다. 가까이서 보는 것은 파트로 만들고 멀리 있는 것만 텍스처로 둔다.
- 재질과 조명을 먼저 만지고 구조를 나중에 고침: 구조 → 큰 가구 → 조명 → 재질 → 작은 소품 순서가 재작업이 적다(보강).

## 영상 방식과 현재 방식 차이
| 영상 방식 | 현재 방식 |
|---|---|
| `Lighting.Technology = Future` | `LightingStyle = Realistic` + `PrioritizeLightingQuality` (`roblox-atmosphere-audio`) |
| SpecialMesh로 아주 얇은 부품 | Part나 MeshPart를 먼저 쓴다(보강) |
| 플러그인으로 Model 크기 조절 | Scale 도구, 속성 `Model.Scale`, 코드 `Model:ScaleTo()` |
| Shift/Alt로 전체 비율 크기 조절 | 2025년 화면 도움말: Alt 균일 크기, Ctrl 피벗 기준, Shift 스냅 끔 |
| Studio 품질 21로만 확인 | 21로 만들고 1에서도 확인. 플레이어 기기는 자동 품질이다 |

## 검증 (Studio Play)
- 점검 코드에 의도하지 않은 `Anchored 꺼짐`, `멀리 치워 둔 파트`, 스크립트가 없다.
- 캐릭터 둘이 문과 통로에서 비켜 갈 수 있고, 벽과 모서리로 뛰어도 빠져나가지 않는다.
- 입구, 방 중앙, 구석에서 본 화면에 빈 천장, 빈 바닥, 떠 있는 소품, 깜빡이는 면이 없다.
- 퍼즐 단서와 출구가 품질 1과 모바일 에뮬레이터에서도 읽힌다.

## 출처 (✔ = 화면 확인)
- ✔ DatBoiEle, 사실적인 실내 https://youtu.be/VqyUKv509ok
- ✔ Ice Guy, 빌딩 팁 5 https://youtu.be/7kqghm8oqa8
- ✔ BONES, 빌딩 팁 5 https://youtu.be/XEXeFYNTrBA
- ✔ Gamer M8, 빌딩 팁 https://youtu.be/0inGfrbe24U
- ✔ Kaiwala, 스냅 단위 https://youtu.be/osm09GiXG6U
- ✔ EndorsedModel, 모델 팁 5 https://youtu.be/6dbvvrM45_o
- ✔ 팝키아, 빌더 강의(자막 없음, 화면 15장) https://youtu.be/3jc6I8By3cA
- 공식(2026-12-22 확인): https://create.roblox.com/docs/tutorials/curriculums/environmental-art/greybox-your-environment · https://create.roblox.com/docs/tutorials/use-case-tutorials/modeling/assemble-modular-environments · https://create.roblox.com/docs/physics/units
