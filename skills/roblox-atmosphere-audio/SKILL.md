---
name: roblox-atmosphere-audio
description: "로블록스 분위기·연출: 조명, 그림자, 낮밤, 어둡게, 하늘/구름, BGM/효과음, 음악 끄기 버튼, 파티클, 공포 분위기. Lighting, ClockTime, PointLight, Sky, Clouds, ColorCorrection, Sound, ParticleEmitter"
---
# 조명·하늘·사운드·파티클

## 언제 쓰나
방/맵의 밝기와 분위기, 시간대, 하늘, 배경음·효과음, 비/번개 연출. 버튼 UI는 `roblox-gui-ui`, 문·E키 상호작용은 `roblox-luau-scripting`, 점프스케어·컷신은 `roblox-story-horror`.

예시 프로젝트의 Rojo 매핑은 `src/shared`, `src/server`, `src/client`(StarterPlayerScripts)뿐이다. Lighting/SoundService/Terrain 값은 Studio에서 직접 넣거나 서버 스크립트(`src/server`)로 설정한다.

## 작업 순서 (Studio)

### 1. 전체 밝기 (`Lighting`)
- `ClockTime`: 14 = 낮, 0 = 자정. `GeographicLatitude`로 해 각도 조정.
- `Ambient`(실내), `OutdoorAmbient`(실외), `Brightness`, `ExposureCompensation`.
- `LightingStyle` = Realistic(사실적, 공포에 적합) 또는 Soft. `PrioritizeLightingQuality` = 켬(조명이 중요한 게임). 둘 다 스크립트로 못 바꾼다.
- `ShadowSoftness`는 Realistic에서만 적용.
- 실내 공포방 시작값 (보강, 눈으로 조정): ClockTime 0, Brightness 1, Ambient (15,15,18), OutdoorAmbient (30,30,40), ExposureCompensation -0.3.

### 2. 색보정 (어둡게/밝게)
`Lighting`에 `ColorCorrectionEffect` 추가 → `Brightness`(음수면 어두워짐), `Contrast`, `Saturation`(음수면 회색톤), `TintColor`. 너무 밝게 하면 눈이 아프다. 공포 시작값(보강): Brightness -0.05, Contrast 0.15, Saturation -0.3.
안개는 `Atmosphere`(Density 0.3~0.5, Color, Haze) (보강).

### 3. 그림자
- 전부 끄기: `Lighting.GlobalShadows = false`.
- 일부만 끄기: 파트들을 다중 선택 → Properties `CastShadow` 해제. 렉을 줄이면서 그림자를 없애는 방법.

### 4. 조명 오브젝트 (파트 안에 넣는다)
| 종류 | 용도 | 주요 속성 |
|---|---|---|
| `PointLight` | 전등, 랜턴 | Brightness, Range(기본 8), Color, Shadows, Enabled |
| `SpotLight` | 손전등, 한 방향 | 위 속성 + `Face`, `Angle` |
| `SurfaceLight` | 창문, 패널 | 위 속성 + `Face` |

- 따뜻한 등불 예: Color (255,170,0), Range 9. 한 파트에 여러 개 넣으면 더 진해진다(단, 성능상 값 조정이 우선 (보강)).
- 캐릭터 랜턴: 작은 투명 파트(이름 `Handle`, Anchored 해제, CanCollide 해제) + PointLight → `Tool`에 넣고 `StarterPack`에 배치. 손에 들면 주변이 밝아진다.

### 5. 하늘·구름
- 기존 `Lighting.Sky` 삭제 → Toolbox에서 "sky" 모델을 넣거나, `Sky` 추가 후 `SkyboxBk/Dn/Ft/Lf/Rt/Up` 6면에 업로드한 이미지를 지정(게임을 먼저 게시해야 Add Image 가능).
- `CelestialBodiesShown`, `MoonAngularSize`.
- 구름: `Workspace.Terrain`에 `Clouds` 삽입 → `Cover`(양, 약 0.5), `Density`(약 0.7), `Color`(회색 = 비구름, 어두운 빨강 = 공포).

### 6. 사운드
- BGM: `Sound`를 `SoundService`에 넣고 `Looped = true`, `Volume` 조정.
- 위치 효과음(문, 발소리): `Sound`를 파트 안에 넣으면 거리에 따라 들린다. `RollOffMinDistance`/`RollOffMaxDistance`.
- 음원: Toolbox(Creator Store) Audio에서 Roblox·제휴사 제공 음원을 우선 사용. 직접 업로드는 권리가 있는 것만(MP3/OGG/WAV/FLAC, 20MB·7분 미만). 비공개 오디오는 해당 게임에 사용 권한을 줘야 재생된다. 상세는 `roblox-publishing`.

### 7. 파티클 (보강: 영상은 비·번개에 파티클을 썼다고만 언급)
파트에 `ParticleEmitter` → Texture, Rate, Lifetime, Speed, Size, Transparency, EmissionDirection. 비: 창밖 넓은 투명 파트(Anchored)에 EmissionDirection = Bottom, Rate 100(모바일 상한이 이미터당 초당 100개, PC 400개. 더 필요하면 이미터를 나눈다), Speed 40, Lifetime 0.6~1. 한 번 터뜨리기는 `emitter:Emit(30)`.

## 코드 패턴

### 낮밤 순환 — `src/server` Script
```lua
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local DAY_SECONDS = 600 -- 게임 속 하루 = 현실 10분

RunService.Heartbeat:Connect(function(dt)
	Lighting.ClockTime = (Lighting.ClockTime + dt * 24 / DAY_SECONDS) % 24
end)
```

### BGM 켜기/끄기 — `src/client` LocalScript (본인에게만 적용)
```lua
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local bgm = SoundService:WaitForChild("BGM") :: Sound
local gui = Instance.new("ScreenGui")
gui.Name = "MusicToggle"
gui.ResetOnSpawn = false

local button = Instance.new("TextButton")
button.Size = UDim2.fromOffset(120, 44)
button.Position = UDim2.new(0, 12, 1, -56)
button.Parent = gui
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local on = true
local function refresh()
	bgm.Volume = on and 0.5 or 0
	button.Text = on and "노래 끄기" or "노래 켜기" -- 버튼은 '누르면 일어날 일'
end
button.Activated:Connect(function()
	on = not on
	refresh()
end)
refresh()
if not bgm.IsPlaying then
	bgm:Play()
end
```

### 번개·전등 깜빡임 — `src/client` 또는 `src/server` ModuleScript
```lua
local TweenService = game:GetService("TweenService")

local function lightning(light: Light, thunder: Sound?)
	local base = light.Brightness
	for _ = 1, 2 do -- 초당 3회를 넘기지 않는다(광과민성)
		light.Brightness = 15
		TweenService:Create(light, TweenInfo.new(0.25), { Brightness = base }):Play()
		task.wait(0.4)
	end
	if thunder then
		thunder:Play()
	end
end

return lightning
```
서버에서 바꾸면 모두에게, 클라이언트에서 바꾸면 본인에게만 보인다. 방 진입자에게만 보여줄 연출은 클라이언트에서 한다.

## 함정·자주 나는 오류
- `ClockTime`을 `while true do ... wait() end`로 무한 증가시키면 프레임률에 따라 속도가 달라진다. 위의 dt 방식 사용.
- 음악 버튼을 서버 `Script`에 넣으면 동작하지 않는다. GUI 클릭은 LocalScript.
- 켜짐 상태와 버튼 글자가 처음부터 어긋나지 않게 초기화한다(영상에서도 지적한 부분).
- Toolbox 모델(하늘, 점프맵, 조명 등)을 넣으면 안의 `Script`/`require(숫자ID)`를 확인해 백도어를 지운다. 랜덤 출처 모델의 스크립트는 기본적으로 삭제.
- 랜덤 음원/이미지의 저작권을 확인한다. "저작권 없음"이라고 적힌 업로드도 보장이 아니다.
- 그림자 있는 동적 조명을 많이 두면 모바일이 느려진다 (보강).
- 랜턴 `Handle`이 Anchored면 캐릭터가 고정된다.

## 영상 방식과 현재 방식 차이
| 영상 방식 | 현재 방식 |
|---|---|
| `Lighting.Technology` = Voxel/ShadowMap/Future | `LightingStyle` + `PrioritizeLightingQuality` (Future≈Realistic+켬, ShadowMap≈Soft+켬, Voxel≈Soft+끔) |
| `wait()` 루프로 ClockTime 증가 | `RunService.Heartbeat` + dt |
| `Humanoid`를 그림자 제거에 활용(이전 영상 언급) | 파트 `CastShadow` 해제 |
| `MouseButton1Click` | `Activated`(터치·게임패드 포함) |
| 옛 View 탭에서 창 열기, Toolbox "Models" 검색 | 최신 Studio는 메뉴 위치가 다르다. Window/Creator Store에서 찾기(미확인) |
| Sound 인스턴스 | 그대로 동작. 동적 믹싱이 필요하면 `AudioPlayer` |
| 영상의 음원 업로드 요금(2021, 길이별 로벅스) | 월 업로드 한도제(본인 인증 2,000개 / 미인증 100개 per 30일) |

## 검증 (Studio Play)
- 낮밤: `ClockTime`이 증가하고 24 다음 0으로 넘어간다.
- 어두운 방: 핵심 단서·문이 랜턴 없이도 읽히는지, 모바일 그래픽 품질 1에서도 확인.
- BGM: 시작 시 재생, 버튼 2회 눌러 끄기/켜기와 글자 일치, 리스폰 후 버튼 유지.
- 2인 테스트: 클라이언트 연출이 상대에게 안 보이는지.
- Output에 오디오 로드 실패(권한) 경고가 없는지.

## 출처 (✔ = 화면 확인)
- ✔ 스크립트 없이 점프맵(하늘·Toolbox) https://youtu.be/DqtQ8gAZuKc
- ✔ 음악 켜고 끄기 버튼 https://youtu.be/0g7tJQtrwdg
- ✔ 맵 어둡게 하기 https://youtu.be/9iwhuRMlyN4
- ✔ 자동 밤낮 https://youtu.be/qBVZeQY5Li8
- ✔ 그림자 없애기 https://youtu.be/idPTWdMM-Iw
- ✔ 포인트 라이트 https://youtu.be/Io0vxC2MITQ
- ✔ 게임 배경(Sky) https://youtu.be/qKojZ5xIlEs
- ✔ 구름·공포 분위기 https://youtu.be/C4oNlN0vtd4
- ✔ 사운드 저작권(음원 삽입) https://youtu.be/EVJPKS8OCWU
- ✔ 도어즈 만들기(번개·비·분위기) https://youtu.be/cxSrXAxjBEY
- 공식 (2026-12-22 확인): https://create.roblox.com/docs/environment/lighting , https://create.roblox.com/docs/audio/assets
