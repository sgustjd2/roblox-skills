---
name: roblox-gui-ui
description: "로블록스 GUI/UI를 만들거나 고칠 때 사용. ScreenGui, SurfaceGui, BillboardGui, 버튼, HUD, 체력바, 로딩화면, 플레이 화면, 모바일 비율, 트윈 효과, UICorner, UIStroke, UIGradient, UIScale, AspectRatio."
---
# 로블록스 GUI/UI

## 언제 쓰나
화면 UI(HUD, 버튼, 팝업, 로딩), 파트 표면 글자(SurfaceGui), 머리 위 태그(BillboardGui)를 만들 때.
기능별 예시 코드(로딩화면, 월드 GUI, 게이지, +1 효과, 사망창, 팀 선택, 소환 메뉴, 음악 버튼, 킬로그)는 [reference.md](reference.md).
결제(개발자 상품)·저장(DataStore)의 서버 처리는 수익화/데이터 관련 스킬에서 다룬다(보강). Studio 빌드/QA는 `roblox-studio-harness`.

## 어느 컨테이너를 쓰나
| 용도 | 객체 | 위치 |
|---|---|---|
| 화면에 고정 | ScreenGui | StarterGui (접속/리스폰 때 PlayerGui로 복사) |
| 파트 면에 글자 | SurfaceGui | 파트의 자식, `Face`로 면 선택 |
| 머리 위/3D 위치에 표시 | BillboardGui | Head 등 파트의 자식, `Size`(Scale=스터드), `StudsOffset` |
| 접속 직후 로딩화면 | ScreenGui + LocalScript | ReplicatedFirst |

요소: Frame(바탕), ScrollingFrame, TextLabel(클릭 불가), TextButton, ImageButton, ImageLabel, TextBox(입력).

## 작업 순서
1. StarterGui에 ScreenGui 추가, 용도별 이름(`HudGui`, `MenuGui`). 죽어도 유지하려면 `ResetOnSpawn = false`.
2. 요소를 넣고 `AnchorPoint`부터 정한다. 가운데 (0.5,0.5), 우하단 (1,1), 좌상단 (0,0).
3. `Position`/`Size`는 Scale 위주. 예) 중앙 창: AnchorPoint (0.5,0.5), Position {0.5,0},{0.5,0}, Size {0.6,0},{0.6,0}.
4. Scale만 쓰면 모바일에서 납작해진다. 비율을 지켜야 하는 요소에 `UIAspectRatioConstraint`(AspectRatio = 디자인 시 가로/세로).
5. 여러 버튼 묶음은 투명 Frame(`BackgroundTransparency = 1`) 하나에 넣고 **Frame에** AspectRatio를 건 뒤 자식은 Scale 배치. 자식마다 걸면 서로 간격이 어긋난다.
6. 글자는 `TextScaled = true` + `UITextSizeConstraint`(Min/Max, 보강).
7. 터치 버튼은 최소 48px 안팎 확보. `UISizeConstraint.MinSize`로 고정(보강).
8. Test 탭 > Device에서 휴대폰·태블릿 확인(영상 시점 메뉴 위치).

Scale 변환을 손으로 하기 번거로우면 영상은 플러그인 AutoScale Lite(Unit Conversion / Add Constraint)를 쓴다. 플러그인은 선택 사항이며 설치 전 제작자를 확인한다(보강).

## 꾸미기 객체 (대상 GUI의 자식으로 추가)
| 객체 | 핵심 속성 |
|---|---|
| UICorner | `CornerRadius` = {0,8} 기본. 크게 주면 알약/원 |
| UIStroke | `Thickness`, `Color`, `LineJoinMode`(Round/Bevel/Miter). `ApplyStrokeMode`: Contextual=글자 외곽선, Border=테두리 |
| UIGradient | `Color`(ColorSequence, 점 여러 개), `Rotation`, `Transparency`. 바탕을 흰색으로 해야 색이 그대로 나온다(보강) |
| UIListLayout / UIGridLayout / UITableLayout / UIPageLayout | 일정 간격 자동 배치. ScrollingFrame과 함께 |
| UIScale | 자식 포함 전체 확대. `Size` 값은 안 바뀜 |

투명도: `BackgroundTransparency`(바탕), `ImageTransparency`, `TextTransparency`는 각각 따로다. 투명 PNG는 `BackgroundTransparency = 1`.
**숨기기는 `Visible`(또는 ScreenGui `Enabled`)로 한다.** 투명도 1인 버튼은 여전히 클릭된다.

## 코드 패턴
LocalScript는 ScreenGui 안(StarterGui) 또는 StarterPlayerScripts에 둔다.
예시 프로젝트(Rojo)는 `src/client` → `StarterPlayerScripts.Client`이고 UI를 코드로 만든다. 새 화면은 `src/client/Ui.luau`의 `Ui.create`를 재사용한다. StarterGui·ReplicatedFirst는 `default.project.json`에 매핑이 없다.

### 버튼 호버/누름 효과 (LocalScript, 버튼의 자식)
Size를 직접 바꾸지 말고 UIScale을 트윈한다. 원래 크기 저장이 필요 없고 레이아웃이 안 깨진다. 가운데 기준으로 줄어들게 하려면 `AnchorPoint` (0.5,0.5).
```lua
local TweenService = game:GetService("TweenService")
local button = script.Parent
local scale = button:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", button)
button.AutoButtonColor = false -- 기본 어두워짐 끄기
local baseColor = button.BackgroundColor3
local info = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function show(s, color, rotation)
	TweenService:Create(scale, info, { Scale = s }):Play()
	TweenService:Create(button, info, { BackgroundColor3 = color, Rotation = rotation }):Play()
end
local function idle() show(1, baseColor, 0) end

button.MouseEnter:Connect(function() show(0.95, baseColor:Lerp(Color3.new(), 0.15), 3) end)
button.MouseLeave:Connect(idle)
button.MouseButton1Down:Connect(function() show(0.9, baseColor, 0) end)
button.MouseButton1Up:Connect(idle)
button.SelectionGained:Connect(function() show(1.05, baseColor, 0) end) -- 게임패드(보강)
button.SelectionLost:Connect(idle)
```
호버는 모바일에 없다고 보고, 기능은 반드시 `Activated`에 연결한다.

### 토글 버튼 (예: 달리기 ON/OFF)
```lua
local player = game:GetService("Players").LocalPlayer
local button = script.Parent
local running = false

local function apply()
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = if running then 28 else 16
	end
	button.Text = if running then "달리기: ON" else "달리기: OFF"
end
button.Activated:Connect(function()
	running = not running
	apply()
end)
player.CharacterAdded:Connect(function(character)
	character:WaitForChild("Humanoid")
	apply() -- 리스폰 후에도 표시와 속도 일치
end)
apply()
```
속도 제한이 게임 규칙상 중요하면 서버에서 검사한다(보강).

### 열기/닫기
```lua
local gui = script.Parent
local panel = gui:WaitForChild("Panel")
gui:WaitForChild("OpenButton").Activated:Connect(function()
	panel.Visible = not panel.Visible
end)
```

## 함정·자주 나는 오류
- StarterGui에 있는 객체를 게임 중에 고쳐도 화면에 안 바뀐다. 실행 중에는 `player.PlayerGui`를 다룬다.
- LocalScript에서 `gui.Button`처럼 바로 접근하면 로드 전이라 nil일 수 있다. `WaitForChild`.
- `ResetOnSpawn = true`(기본)면 리스폰 때 UI와 상태가 초기화된다.
- AnchorPoint를 나중에 바꾸면 위치가 밀린다. 바꾼 뒤 Position 재설정.
- 버튼을 Frame 안으로 옮기면 스크립트 경로(`script.Parent...`)가 깨진다.
- 이미지가 안 뜨거나 분홍/빈 칸이면 업로드한 Image ID인지(Decal ID 아님), 게시된 게임인지, 검수 중인지 확인(보강).
- 화면에서 숨기거나 팀별로 안 보이게 하는 것은 보안이 아니다. 클라이언트는 PlayerGui를 볼 수 있다. 권한은 서버에서 검사.
- 버튼 → RemoteEvent → 서버: 서버는 인자 타입, 허용 목록, 쿨다운, 조건(팀/돈/해금)을 검사한다. 재화·아이템은 서버만 바꾼다.
- 여러 ScreenGui의 버튼이 겹치면 위치를 나누고 `DisplayOrder`로 앞뒤를 정한다.
- Toolbox GUI 모델(영상 다수가 사용)은 삽입 후 모든 Script를 열어 `require(숫자)`, `getfenv`, `loadstring`, 난독화 문자열을 확인한다.

## 영상 방식과 현재 방식 차이
| 영상 | 현재 |
|---|---|
| `MouseButton1Click` | `Activated` (마우스·터치·게임패드) |
| `GuiObject:TweenSize/TweenPosition` | 지원 중단 표시됨 → `TweenService:Create` |
| `wait()`, `while wait()` 반복 | `task.wait`, 가능하면 이벤트/트윈 |
| `Mouse.KeyUp` / `KeyCode` 직접 비교 | `UserInputService.InputBegan`(gameProcessed 검사) 또는 `ContextActionService` |
| `Humanoid.Health = 0`을 LocalScript에서 (리셋 버튼) | 내 캐릭터는 동작하지만 서버 로직이 필요하면 RemoteEvent로 서버 처리(보강) |
| `roblox.com/Thumbs/Avatar.ashx` URL | `Players:GetUserThumbnailAsync` |
| `StarterGui:SetCore("ChatMakeSystemMessage")` | `TextChannel:DisplaySystemMessage` |
| `Font`, `FontSize` | `FontFace`, `TextSize` |
| `IgnoreGuiInset`만으로 상단 처리 | `ScreenInsets`(CoreUISafeInsets 등)로 노치·상단바 대응 (값별 동작 미확인) |
| View 탭에서 Explorer/Properties, Test > Device | 최신 Studio는 리본 구성이 다를 수 있음(미확인) |

## 검증 (Studio Play)
- Device 에뮬레이터: 좁은 휴대폰 가로/세로, 태블릿, 1920x1080에서 잘림·겹침·납작함 없음, 상단바/점프 버튼 안 가림.
- 리스폰 후 UI가 의도대로 유지/초기화되고 연결이 중복되지 않음(버튼 1회 = 동작 1회).
- 터치로 모든 버튼 동작, 키보드 없이 핵심 기능 가능.
- Test > 2 Players로 내 UI가 남에게 안 뜨는지, 팀 UI·월드 GUI 확인.
- Output에 `Infinite yield possible`, nil 인덱스 오류 없음.

## 출처
@YellotStudio. ✔ = 화면 캡처 확인, 나머지는 자막·설명란.
- ✔ GUI 기초 https://youtu.be/RLGkAltZFgc
- ✔ UI 꾸미기 https://youtu.be/iFLt01u2aKo
- ✔ 기기별 비율/위치 https://youtu.be/wssBnIAsNq8
- ✔ 버튼 효과 https://youtu.be/2-J-3YI9G4U
- ✔ SurfaceGui 글자 https://youtu.be/Fi-rne6xZ3M
- ✔ 리셋 버튼 https://youtu.be/E62rth_x19Y
- ✔ 플레이/로딩 화면 https://youtu.be/gZ8HoAxJG5I
- ✔ 머리 위 GUI https://youtu.be/3AGCt6qS6uA
- ✔ 사망 화면 https://youtu.be/3V6LcTDIatw
- ✔ HP/EXP HUD https://youtu.be/BedEBvqFCLU
- ✔ 클릭 +1 효과 https://youtu.be/zas9NwqENU8
- ✔ 자동차 소환 GUI https://youtu.be/N-xW1A6JYPU
- NPC 대화 GUI https://youtu.be/E8qlWxj5FgU
- 팀 선택 GUI https://youtu.be/4x39tPVWNbI
- 달리기 버튼 https://youtu.be/3nwKf_Pl6nI
- 팀 전용 GUI https://youtu.be/wa5nMiSvnec
- 스테이지 이동 GUI https://youtu.be/pnltIajNFDE
- 음악 버튼/선곡 https://youtu.be/r8oe8CuUVAo
- 킬로그 https://youtu.be/ABxkAVSwsug
- 투명도 https://youtu.be/j85vQiJ3tbw
- 모바일 엎드리기 버튼 https://youtu.be/XiQ3U5Zn784

공식 문서(2026-12-22 확인): TweenSize 지원 중단 표시 https://create.roblox.com/docs/reference/engine/classes/GuiObject
