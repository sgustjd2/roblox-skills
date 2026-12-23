---
name: roblox-animation
description: "로블록스 애니메이션: Animation Editor, Moon Animator 2, 업로드 ID·재생, 걷기 애니 교체, 춤추는 동상, 댄스 버튼, 도구 휘두르기, 컷신 카메라, 영상 모션 캡처. Animator, AnimationTrack, cutscene, TweenService, emote"
---
# 로블록스 애니메이션·컷신

## 언제 쓰나
캐릭터·NPC·파트를 움직이거나 카메라 연출을 만들 때.
관련: `roblox-story-horror`(대화·연출 흐름), `roblox-combat-npc`(데미지 판정), `roblox-part-gimmicks`(파트 반복 이동은 애니보다 Tween/Constraint), `roblox-gui-ui`(버튼).

## 작업 순서

### 1. 도구 선택
- **Animation Editor**(내장, 무료): Avatar 탭 > `Rig Builder`로 R6/R15 더미 생성 > Animation Editor(Clip Editor) > 더미 클릭 > 이름 입력.
- **Moon Animator 2**(유료 플러그인, create.roblox.com/store asset 4725618216. 영상 시점 1,700 로벅스, 현재 가격 미확인): 여러 캐릭터·파트·모델·카메라 연출, 영상 제작용.
- 게임 아바타 타입(Game Settings > Avatar R6/R15)과 **같은 리그**로 만들어야 한다.

### 2. Animation Editor
- 0초에 시작 자세 → 시간축 이동 → 파츠 회전/이동 → 스페이스바 확인.
- 걷기처럼 반복: 시작 키프레임을 Ctrl+C / Ctrl+V로 끝에 복사 + Loop 켜기. 빠르면 키프레임 간격을 넓힌다.
- 점 3개 메뉴에서 `Set Animation Priority`(Idle/Movement/Action), `Publish to Roblox` → ID 복사.

### 3. Moon Animator 2
- 새 파일 → 대상 선택 후 `+`로 추가. 캐릭터는 리그 애니메이션, Part는 `CFrame/Size/Color/Transparency` 트랙 선택.
- Model은 `PrimaryPart` 필수(Properties의 PrimaryPart 클릭 후 중앙 파트 지정).
- 키: `R` 이동/회전 전환, `+` 키프레임 추가, `Del` 삭제, Ctrl+C/V 복사, `7` 키프레임 편집(값 직접 입력, Ease Style: Linear/Back/Quart 등, In/Out; None은 즉시 전환).
- File: Save / File Settings(타임라인 길이·FPS, 영상 15초·60fps) / Toggle Loop / Export Rigs / Hide UI(Ctrl+H).
- Camera 메뉴 > Add: 시점을 잡고 키프레임을 찍으면 카메라 무빙.
- 표정: 캐릭터 Head의 face Decal `Texture`를 트랙에 추가(편집기 재생용. 업로드 애니에는 안 담긴다).
- 게임에 쓰기: `Export Rigs` → 리그 하위에 생긴 KeyframeSequence 우클릭 `Save to Roblox` → ID. **캐릭터(리그) 애니만** 업로드된다. 파트·카메라·속성 트랙은 안 되고, 캐릭터가 여러 명이면 각각 따로 만들어 올린다.
- 영상 녹화: Hide UI, Device Emulator를 1920x1080으로, OBS 게임 캡처에서 Studio 창 선택.

### 4. 업로드 권한
애니메이션 소유자(개인/그룹)가 게임 소유자와 같아야 재생된다. 그룹 게임이면 Publish 때 Creator를 그룹으로. 다르면 `Failed to load animation` 권한 오류.

### 5. 영상에서 모션 뽑기 (Animation Capture, 베타)
File > Beta Features > `Live Animation Creator` 켜기 → Clip Editor에서 R15 리그 > `⋯` > Import > Live Animation Creator → Choose Video(.mp4/.mov, 15초 미만, 한 사람, 고정 카메라, 전신) → 약 1분 후 키프레임 생성 → 다듬고 Publish. 타인의 영상·안무는 권리를 확인한다.

## 코드 패턴
`Animation` 인스턴스의 `AnimationId = "rbxassetid://ID"`. Rojo: 서버는 `src/server`, 클라이언트는 `src/client`.

### 춤추는 동상: Script(동상 모델 안, 또는 ServerScriptService에서 태그 순회)
동상 만들기: 리그 더미나 `CreateHumanoidModelFromUserIdAsync`로 캐릭터를 불러오고 **HumanoidRootPart만 Anchored**.
```lua
local rig = script.Parent
local humanoid = rig:WaitForChild("Humanoid")
local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)

local track = animator:LoadAnimation(script:WaitForChild("Dance")) -- Animation
track.Looped = true
track:Play()
```

### 걷기·달리기 교체: Script(ServerScriptService)
```lua
local WALK = "rbxassetid://0" -- 내 애니 ID

game:GetService("Players").PlayerAdded:Connect(function(player)
	player.CharacterAppearanceLoaded:Connect(function(character)
		local animate = character:WaitForChild("Animate")
		animate.walk.WalkAnim.AnimationId = WALK
		animate.run.RunAnim.AnimationId = WALK
	end)
end)
```
영상 방식(Play 중 캐릭터의 `Animate`를 복사해 StarterCharacterScripts에 넣고 ID 교체)도 동작하지만 기본 스크립트가 갱신돼도 복사본은 그대로다.

### 도구 휘두르기(2동작 번갈아): LocalScript(Tool 안, Tool에 Animation `Swing1`,`Swing2`)
```lua
local tool = script.Parent
local tracks, index, busy = {}, 1, false

tool.Equipped:Connect(function()
	local animator = tool.Parent:WaitForChild("Humanoid"):WaitForChild("Animator")
	tracks = { animator:LoadAnimation(tool.Swing1), animator:LoadAnimation(tool.Swing2) }
end)

tool.Activated:Connect(function()
	if busy or not tracks[index] then return end
	busy = true
	tracks[index]:Play()
	task.wait(0.7) -- 애니 길이에 맞춘다
	index = index % #tracks + 1
	busy = false
end)
```
자기 캐릭터 애니는 다른 플레이어에게도 복제된다. **데미지·보상은 서버에서 쿨타임·거리를 다시 검증**한다.

### 댄스 버튼: LocalScript(버튼 안)
```lua
local player = game:GetService("Players").LocalPlayer
local button = script.Parent
local track

button.Activated:Connect(function()
	if track and track.IsPlaying then
		track:Stop()
		return
	end
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	track = humanoid:WaitForChild("Animator"):LoadAnimation(button.Dance)
	track.Priority = Enum.AnimationPriority.Action
	track.Looped = true
	track:Play()
end)
```
ScreenGui는 `ResetOnSpawn` 기본값이면 리스폰 때 track 참조도 새로 시작한다. 상점 이모트는 영상의 `InsertService:LoadAsset`으로 ID를 캐내지 말고 서버에서 `HumanoidDescription:AddEmote(이름, 에셋ID)` 적용 후 `humanoid:PlayEmoteAsync(이름)`(보강).

### 컷신 카메라: LocalScript(StarterPlayerScripts)
Workspace에 Model `CutsceneCams`(StreamingEnabled면 `ModelStreamingMode=Persistent`, 보강), 안에 파트 `1`,`2`,`3`...(투명, Anchored, CanCollide 끔, **파트 앞면이 카메라 방향**).
```lua
local TweenService = game:GetService("TweenService")
local player = game:GetService("Players").LocalPlayer
local camera = workspace.CurrentCamera
local shots = workspace:WaitForChild("CutsceneCams")

local function playCutscene(secondsPerShot)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = shots:WaitForChild("1").CFrame
	local i = 2
	while shots:FindFirstChild(tostring(i)) do
		local tween = TweenService:Create(camera,
			TweenInfo.new(secondsPerShot, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
			{ CFrame = shots[tostring(i)].CFrame })
		tween:Play()
		tween.Completed:Wait()
		i += 1
	end
	camera.CameraType = Enum.CameraType.Custom
	local character = player.Character or player.CharacterAdded:Wait()
	camera.CameraSubject = character:WaitForChild("Humanoid")
end

playCutscene(3) -- 대화 종료·RemoteEvent 시점에서 호출. 샷 추가는 파트만 늘리면 된다
```
컷신 중 조작 잠금과 건너뛰기 버튼을 둔다(보강).

## 함정·자주 나는 오류
- R6 게임에 R15 애니(반대도): 아무것도 안 움직인다.
- 애니가 잠깐 보이고 기본 동작에 덮임: Priority를 `Action`으로.
- 동상이 안 움직임: HumanoidRootPart 외 파츠까지 Anchored. 동상이 끌려다님: Root Anchored 누락.
- 캐릭터에 고정 파트를 붙인 소품이 `Anchored`면 애니가 멈춘다.
- ID 자리에 웹 페이지 주소를 넣지 말고 `rbxassetid://숫자`.
- `CharacterAdded` 전에 `LocalPlayer.Character`를 읽어 nil.
- 캐릭터를 매번 `LoadAnimation`만 반복하면 트랙 한도에 걸린다. 한 번 로드해 재사용.

## 영상 방식과 현재 방식 차이
| 영상 방식 | 현재 방식 |
|---|---|
| `Humanoid:LoadAnimation` | `Animator:LoadAnimation` |
| `wait()` | `task.wait()`, `tween.Completed:Wait()` |
| Activated 연결 2개 + 플래그 | 연결 1개 + 인덱스 |
| 컷신 파트 a,b,c,d를 코드에 나열 | 번호 파트 반복 |
| `InsertService:LoadAsset`로 이모트 ID 추출 | `HumanoidDescription` 이모트 |
| 게임 설정에서 Scripts 창 업로드, 웹 "만들기" 탭 | Editor의 Publish to Roblox, Creator Dashboard |
| Plugins 탭 Build Rig / Animation Editor | Avatar 탭 |

## 검증 (Studio Play, 게시된 장소)
- Output에 `Failed to load animation` 없음.
- Test > Clients and Servers 2인으로 상대 화면에서도 춤·공격 모션이 보이는지.
- 리스폰 후에도 걷기 교체·버튼·도구가 동작.
- 컷신 후 카메라가 캐릭터로 돌아오고, 컷신 중 죽어도 멈추지 않는지.

## 출처 (✔ = 화면 확인)
- Moon 기초 https://youtu.be/W5mXrF2DVjI · ✔ 캐릭터편 https://youtu.be/dBaqkgog24U · ✔ 파트·모델편 https://youtu.be/MJpnZ8JckE0
- 녹화 https://youtu.be/8OnfApEUwJ4 · 유튜브 업로드 https://youtu.be/TZ-AGR9BbsE
- ✔ 게임 적용·컷신 https://youtu.be/TUWMvWQ_pek · ✔ 컷신 카메라 https://youtu.be/i-1ny74OEg0
- ✔ 춤추는 동상 https://youtu.be/GrrB4ssHeIE · ✔ 영상 모션 캡처 https://youtu.be/XAWjQWUqqKg (쇼츠 https://youtu.be/Jjvb5gtkNI8)
- ✔ 걷기 교체 https://youtu.be/rN4txHrb2KM · ✔ 댄스 GUI https://youtu.be/kHJbBMzNMU8 · ✔ 무기 애니 https://youtu.be/JoTmFyeAHxI
- 걷는 모션·동상 https://youtu.be/KOTKQtxurAk
- 공식(2026-12-22 확인): https://create.roblox.com/docs/animation/using · https://create.roblox.com/docs/animation/capture · https://create.roblox.com/docs/reference/engine/classes/Humanoid · 권한: https://create.roblox.com/docs/projects/transfer-animations (검색 요약)
