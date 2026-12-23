---
name: roblox-vfx
description: "로블록스 이펙트(VFX) 제작: 파티클, 빔, 레이저, 트레일, 오라, 타격·폭발 효과, 플립북, 이펙트 재생·정리, 모바일 부하. ParticleEmitter, Beam, Trail, Attachment, Flipbook, Emit, LightEmission, Squash"
---
# 이펙트(VFX): 파티클·빔·트레일

## 언제 쓰나
한 번 터지는 효과(타격, 정답, 폭발), 계속 도는 효과(오라, 마법진, 레이저), 움직임 잔상을 만들고 스크립트로 재생할 때.
비·안개·조명·색보정·소리는 `roblox-atmosphere-audio`, 애니메이션 이벤트는 `roblox-animation`, 데미지 판정은 `roblox-combat-npc`, 전체 렉 측정과 거리 컬링 코드는 `roblox-performance`.

## 작업 순서 (Studio)

### 1. 종류 고르기
| 원하는 것 | 객체 | 필요한 것 |
|---|---|---|
| 불꽃, 연기, 반짝임, 바닥 문양 | `ParticleEmitter` | `Attachment` 또는 파트 안에 넣기 |
| 두 점을 잇는 광선, 레이저, 빛 기둥, 원형 구역 벽 | `Beam` | 서로 다른 `Attachment` 2개 |
| 움직이는 물체의 잔상 | `Trail` | 같은 파트의 `Attachment` 2개(간격 = 폭) |
| 주변을 실제로 밝히기 | `PointLight` | `LightEmission`은 주변을 비추지 않는다 |

`Attachment`에 넣으면 위치·방향이 대상을 따라간다. 단 `Shape`가 Sphere/Cylinder면 어태치먼트에서 모양이 제대로 안 나오므로 파트에 넣는다(공식).

### 2. 폴더 구조
`ReplicatedStorage/VFX/<이름>` = `Attachment` 하나, 그 안에 이미터 여러 개. 전부 `Enabled = false`. 이미터마다 Attribute `EmitCount`(number)로 터뜨릴 개수를 저장한다. 텍스처 이펙트는 Studio에서 만들므로 Rojo로 관리하려면 모델을 `.rbxm`으로 내보내 프로젝트에 매핑해야 한다. 재생 코드는 `src/client`.

### 3. ParticleEmitter 핵심 속성
- **빛나는 효과**: `LightEmission` 1(가산 혼합), `LightInfluence` 0, `Brightness` 1~10(`LightInfluence` 0일 때 작동), 색은 밝게. 연기·먼지처럼 어두운 것은 `LightEmission` 0. 가산 혼합에서 검은색은 안 보인다.
- **바닥에 눕히기**: `Orientation = VelocityPerpendicular`, `EmissionDirection = Top`, `Speed` 0.001. 정확히 0이면 방향이 없으니 아주 작은 값을 준다. 속도 방향으로 길게: `VelocityParallel` + `Squash`.
- **페이드**: `Transparency` 시퀀스 1 → 0(20% 지점) → 1. 갑자기 나타나거나 끊기지 않는다.
- **커지기**: `Size` 시퀀스 0 → 목표값. **반복 티 없애기**: `Rotation` -360~360, `Lifetime`·`Speed`는 범위로.
- **중력·감속**: `Acceleration` Y 음수, 밖으로 튀었다 멈추기는 큰 `Speed` + `Drag`.
- **따라오기**: `LockedToPart` 켜면 이미 나온 입자도 같이 움직인다. 오라는 켬, 먼지는 끔.
- **앞뒤 순서**: `ZOffset`. **전체 속도**: `TimeScale`.

바닥 오라 레이어 예(화면 확인한 시작값, 눈으로 조정):

| 레이어 | Lifetime | Rate | Speed | SpreadAngle | 메모 |
|---|---|---|---|---|---|
| 바닥 문양 | 0.4~1.2 | 10~ | 0.001 | 0,0 | VelocityPerpendicular, RotSpeed -50~50 |
| 튀는 입자 | 0.5~1.3 | 20~25 | 2~12 | 80,80 | 작은 점 텍스처 |
| 별·플레어 | 0.4~1.4 | 24 | 5~35 | 90,90 | 작게, Rotation 고정 가능 |
| 연기 | 길게 | 낮게 | 느리게 | - | 아주 투명하게 |

영상은 Rate를 75까지 올리지만 모바일 상한과 합산 비용 때문에 낮은 값부터 시작한다.

### 4. 플립북(움직이는 텍스처)
- 텍스처 한 장에 프레임을 격자로 배치 → `FlipbookLayout` Grid2x2 / 4x4 / 8x8 / Custom(`FlipbookSizeX`,`FlipbookSizeY`). 격자가 그대로 보이면 이 값이 None이거나 틀린 것이다.
- 텍스처 크기는 격자 수의 정확한 배수여야 한다. 문제가 있으면 `FlipbookIncompatible`에 메시지가 나온다.
- `FlipbookMode`: OneShot(폭발, 연기 한 번. 수명에 맞춰 재생되고 `FlipbookFramerate`는 무시) / Loop / PingPong / Random. Loop면 `FlipbookFramerate`(최대 30)와 `FlipbookStartRandom`을 쓴다.

### 5. Beam
1. 파트에 `Attachment` 2개, `Beam` 1개 → `Attachment0`, `Attachment1` 지정.
2. 텍스처는 빔 진행 방향(가로)으로 이어지는 이음매 없는 이미지. 방향이 틀리면 이미지를 회전해 다시 올린다.
3. `TextureMode`: Stretch는 전체에 `TextureLength`회 반복, Wrap/Static은 길이(스터드) ÷ `TextureLength`회 반복. 길이가 변하는 광선은 Wrap이 무늬가 덜 늘어난다.
4. `TextureSpeed` 음수면 반대로 흐른다. 양 끝은 `Transparency` 시퀀스로 투명하게.
5. **두 겹**: 불투명한 중심 빔 + 더 넓고 투명한 빔. 속도를 서로 다르게(예: 2와 1.5), `ZOffset`을 0 / 0.01로 달리해 깜빡임(Z-fighting)을 막는다.
6. 시작점·끝점에 짧은 파티클을 놓아 끊긴 단면을 가린다.
7. 곡선: `CurveSize0/1` + `Segments`(기본 10). 색·투명도 키포인트가 n개면 `Segments`는 n-1 이상.
8. 납작해 보이면 `FaceCamera` 켬. 원형 벽에서는 끈다.

**원형 구역 벽**: 반원 빔 2개. 지름 양 끝에 어태치먼트를 놓고 둘 다 +X축(노란 화살표 쪽)이 같은 접선 방향을 보게 한다. 반지름 r이면 `CurveSize` 크기는 약 `4/3 * r`(보강, 베지어 계산). 빔1은 (+값, -값), 빔2는 (-값, +값). 크기를 바꾸면 다시 계산해야 하며 안 하면 달걀 모양이 된다. 띠가 바닥에 누우면 두 어태치먼트를 X축으로 90° 돌린다. `TextureMode`는 Stretch, 위쪽이 투명한 그라데이션 텍스처.

### 6. Trail (공식 문서 기반 보강: 영상은 종류만 언급)
`Attachment0/1`을 칼날의 밑동과 끝에 둔다. `Lifetime` 기본 2초(0.01~20)라 휘두르기는 0.15~0.3으로 줄인다. `WidthScale` 1 → 0이면 꼬리가 가늘어진다. 동작 중에만 `Enabled`를 켜고, 순간이동 전에는 끄고 `Clear()`를 부른다.

## 코드 패턴

### 재생 모듈: `src/client/Vfx.luau` (ModuleScript)
```lua
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local Vfx = {}

-- 한 번 터뜨리기. template: 이미터를 담은 Attachment
function Vfx.burst(template: Attachment, at: CFrame, parent: BasePart?)
	local holder = template:Clone()
	holder.Parent = parent or workspace.Terrain
	holder.WorldCFrame = at

	task.wait() -- 생성한 프레임에 Emit하면 안 보일 수 있어 한 프레임 미룬다
	local longest = 0
	for _, item in holder:GetDescendants() do
		if item:IsA("ParticleEmitter") then
			item.Enabled = false
			item:Emit(item:GetAttribute("EmitCount") or 10)
			longest = math.max(longest, item.Lifetime.Max / math.max(item.TimeScale, 0.05))
		end
	end
	Debris:AddItem(holder, longest + 0.2) -- 마지막 입자가 사라진 뒤 제거
end

-- 계속 도는 효과 켜기/끄기. 끌 때 남은 입자는 수명대로 자연히 사라진다
function Vfx.setLoop(root: Instance, on: boolean)
	for _, item in root:GetDescendants() do
		if item:IsA("ParticleEmitter") or item:IsA("Beam") or item:IsA("Trail") then
			item.Enabled = on
		end
	end
end

-- 빔을 폭으로 펼치고 접기. 원래 폭은 Attribute에 보관
function Vfx.fadeBeam(beam: Beam, on: boolean, seconds: number)
	local w0 = beam:GetAttribute("BaseWidth0")
	local w1 = beam:GetAttribute("BaseWidth1")
	if not w0 or not w1 then
		w0, w1 = beam.Width0, beam.Width1
		beam:SetAttribute("BaseWidth0", w0)
		beam:SetAttribute("BaseWidth1", w1)
	end
	if on and not beam.Enabled then
		beam.Width0, beam.Width1 = 0, 0
		beam.Enabled = true
	end
	local tween = TweenService:Create(beam, TweenInfo.new(seconds), {
		Width0 = on and w0 or 0,
		Width1 = on and w1 or 0,
	})
	if not on then
		tween.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed then
				beam.Enabled = false
			end
		end)
	end
	tween:Play()
end

return Vfx
```
`burst`는 한 프레임 기다리므로 바로 이어서 할 일이 있으면 `task.spawn(Vfx.burst, ...)`.

### 모두에게 보이기: 서버는 신호만, 재생은 각 클라이언트
서버가 결과를 정한 뒤(판정·거리·쿨다운 검증) 이름과 위치만 보낸다. 놓쳐도 되는 연출이므로 `UnreliableRemoteEvent`가 맞다.
```lua
-- src/server: 서버 판정이 끝난 뒤
playVfx:FireAllClients("Impact", hitCFrame) -- playVfx: ReplicatedStorage의 UnreliableRemoteEvent
```
```lua
-- src/client (LocalScript)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Vfx = require(script.Parent.Vfx)
local folder = ReplicatedStorage:WaitForChild("VFX")
local MAX_DISTANCE = 150

ReplicatedStorage:WaitForChild("PlayVfx").OnClientEvent:Connect(function(name: string, at: CFrame)
	local template = folder:FindFirstChild(name)
	local camera = workspace.CurrentCamera
	if template and camera and (camera.CFrame.Position - at.Position).Magnitude < MAX_DISTANCE then
		Vfx.burst(template, at)
	end
end)
```
내 캐릭터 효과는 입력 즉시 로컬에서 재생하고, 서버 신호에서는 본인을 제외한다(두 번 재생 방지). 클라이언트가 보낸 조준 위치를 그대로 믿지 말고 서버에서 숫자 검사, 사거리 제한, Raycast를 다시 한다. 애니메이션과 맞출 때는 `track:GetMarkerReachedSignal("이벤트이름")`에서 `burst`.

## 모바일 부하
- 이미터 하나의 생성 상한: PC 초당 400개, 모바일 초당 100개. 수명 상한 20초. 화면에 동시에 있는 수는 대략 `Rate × Lifetime`.
- 비용의 큰 부분은 개수보다 **화면을 덮는 투명 면의 겹침**(오버드로). 큰 연기를 여러 겹 쌓지 않는다.
- 이미터·빔은 같은 텍스처를 써도 각각 드로우콜 1개로 잡힌다(Crusherfire 측정, 공식 수치 미확인). 레이어 10개짜리 오라 × 플레이어 수를 계산해 본다.
- 메모리가 부족한 기기는 플립북이 자동으로 꺼진다. 첫 프레임만 보여도 어색하지 않은 텍스처를 쓰고, 작은 해상도와 텍스처 재사용을 우선한다.
- 실행 중 이미터 속성을 매 프레임 바꾸지 않는다(비싸다고 공식 문서가 명시).

## 함정·자주 나는 오류
- `Enabled = true`로 저장된 이미터를 복제하면 정리될 때까지 계속 나온다. 원본은 항상 꺼 둔다.
- 재생 후 바로 `Destroy()`하면 입자가 즉시 사라진다. 수명만큼 기다린다.
- 빔이 안 보임: 어태치먼트 하나가 비었거나 둘이 같음, `Width` 0, `Transparency` 1.
- 플러그인의 크기 일괄 조절이 빔에는 적용되지 않는 경우가 있다(영상). 빔 폭은 따로 맞춘다.
- 리스폰하면 캐릭터에 붙인 효과가 사라진다. `CharacterAdded`에서 다시 붙인다.
- 번쩍임은 초당 3회를 넘기지 않는다. `GuiService.ReducedMotionEnabled`가 켜졌으면 번쩍임·흔들림을 줄인다(보강).
- Toolbox VFX 팩은 텍스처만 필요할 때가 많다. 안의 스크립트를 삭제하고, 텍스처 사용 권한을 확인한다. 영상에 나온 플러그인(VFX Studio, Ro's Particle Editor, ZonitoVisuals)은 편집 보조용이며 설치 전 제작자·권한을 점검한다. 없어도 위 작업은 전부 된다.

## 영상 방식과 현재 방식 차이
| 영상 방식 | 권장 방식 |
|---|---|
| 모두에게 보이려고 서버에서 VFX 복제·`Emit` | 서버는 신호만, 각 클라이언트에서 재생(공식 성능 문서) |
| `Mouse.Hit.Position`을 서버로 전송 | 서버에서 거리·숫자 검증 + Raycast 재판정 |
| `Emit(emitter.Rate)` | `EmitCount` Attribute로 개수를 따로 지정 |
| 바닥 효과 파트를 서버에서 계속 위치 갱신 | 캐릭터에 `Attachment`로 붙이거나 클라이언트에서 갱신 |
| `Instance.new("Attachment", parent)` | 속성 설정 후 마지막에 `Parent` 지정 |

## 검증 (Studio Play)
- Test 탭에서 플레이어 2명으로 실행: 양쪽에 한 번씩만 보인다.
- 20번 연속 재생한 뒤 `workspace.Terrain`에 어태치먼트가 남지 않는다.
- Studio Editor Quality Level 최저·최고에서 모두 읽힌다.
- 효과 전후 드로우콜(`Shift+F2`)과 실제 휴대폰 프레임을 비교한다.
- Output에 텍스처 로드 실패나 플립북 호환 경고가 없다.

## 출처 (✔ = 화면 확인)
- ✔ TerKungTH, VFX/ParticleEmitter 오라 (자막 없음, 화면 캡처로 확인) https://youtu.be/OxFo5lRNR0c
- ✔ Paul1Rb, Beams Can Make Amazing VFX https://youtu.be/yK_BSF3p8sk
- ✔ Develuper, How to ACTUALLY Use VFX https://youtu.be/TkNZETIu0CM
- ✔ Jam Pro, VFX Beams Tutorial https://youtu.be/exWx1kYy0P0
- ✔ Twist VFX, Simple Beam Effect https://youtu.be/1swzmhdnylI
- 공식 (2026-12-22 확인): https://create.roblox.com/docs/effects/particle-emitters , https://create.roblox.com/docs/effects/beams , https://create.roblox.com/docs/reference/engine/classes/ParticleEmitter , https://create.roblox.com/docs/reference/engine/classes/Beam , https://create.roblox.com/docs/reference/engine/classes/Trail , https://create.roblox.com/docs/performance-optimization/improve
