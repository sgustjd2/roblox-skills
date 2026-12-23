# roblox-gui-ui 기능별 레시피

## 1. 로딩화면 + 플레이 버튼
영상 구성: `PlayGui` = 검은 Frame(로고, 로딩 표시) + 메인(게임 시작/튜토리얼/개발자들), Lighting의 `BlurEffect`, 맵 높은 곳의 `CameraPart`(Anchored, Transparency 1, CanCollide off). LocalScript는 ReplicatedFirst.
```lua
-- ReplicatedFirst/Loading (LocalScript). 자식으로 LoadingGui(ScreenGui: Cover, PlayButton)
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Lighting = game:GetService("Lighting")
local ContentProvider = game:GetService("ContentProvider")

local gui = script:WaitForChild("LoadingGui")
gui.ResetOnSpawn = false
gui.DisplayOrder = 100
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

local blur = Instance.new("BlurEffect")
blur.Size = 16
blur.Parent = Lighting

pcall(ContentProvider.PreloadAsync, ContentProvider, { gui })
if not game:IsLoaded() then game.Loaded:Wait() end

local camera = workspace.CurrentCamera
local part = workspace:WaitForChild("CameraPart", 10)
if part then
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = part.CFrame
end

gui.Cover.Visible = false
gui.PlayButton.Visible = true
gui.PlayButton.Activated:Once(function()
	blur:Destroy()
	camera.CameraType = Enum.CameraType.Custom
	gui:Destroy()
end)
```
StreamingEnabled에서는 먼 `CameraPart`가 늦게 올 수 있으니 좌표를 코드에 두는 편이 안전하다(보강). 메뉴 중 캐릭터가 조작될 수 있음에 주의.

## 2. SurfaceGui (안내판)
파트 > SurfaceGui > TextLabel. 글자가 안 보이면 `Face`가 다른 면이다. TextLabel `Size = {1,0},{1,0}`, `TextScaled = true`.
해상도는 `SizingMode = PixelsPerStud` + `PixelsPerStud` 50 안팎(보강). ScreenGui와 달리 Scale 기준은 화면이 아니라 파트 면이다.
플레이어별로 누르는 SurfaceGui 버튼은 StarterGui에 두고 `Adornee`로 파트를 지정해야 입력이 된다(보강).

## 3. 머리 위 태그 (BillboardGui, 서버 Script)
템플릿 `ReplicatedStorage.TextTag`(BillboardGui > TextLabel), 트리거 파트 안에 Script. 얇은 선은 밟힘 판정이 새므로 넓은 투명 파트로 감지한다.
```lua
local Players = game:GetService("Players")
local template = game:GetService("ReplicatedStorage"):WaitForChild("TextTag")

script.Parent.Touched:Connect(function(hit)
	local character = hit.Parent
	if not Players:GetPlayerFromCharacter(character) then return end
	local head = character:FindFirstChild("Head")
	if head and not head:FindFirstChild(template.Name) then
		template:Clone().Parent = head -- 원본이 아니라 복제본을 옮긴다
	end
end)
```
영상 설명란 코드는 복제만 하고 원본 `Tag`를 옮기는 버그가 있다(두 번째부터 안 뜸).

## 4. HUD 게이지 (HP/EXP) + 프로필 사진 (LocalScript)
구조: `Profile`(AspectRatio) > Avatar, HpBar > Fill/Label, ExpBar > Fill/Label. Fill의 Size X Scale = 비율.
```lua
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local root = script.Parent:WaitForChild("Profile")

local ok, image = pcall(Players.GetUserThumbnailAsync, Players, player.UserId,
	Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
if ok then root.Avatar.Image = image end

local function setBar(bar, value, max, label)
	local ratio = if max > 0 then math.clamp(value / max, 0, 1) else 0
	TweenService:Create(bar.Fill, TweenInfo.new(0.2), { Size = UDim2.fromScale(ratio, 1) }):Play()
	bar.Label.Text = `{label}: {math.floor(value)} / {math.floor(max)}`
end

local function bind(character)
	local humanoid = character:WaitForChild("Humanoid")
	local function update() setBar(root.HpBar, humanoid.Health, humanoid.MaxHealth, "HP") end
	humanoid.HealthChanged:Connect(update)
	humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(update)
	update()
end
player.CharacterAdded:Connect(bind)
if player.Character then bind(player.Character) end
```
EXP·돈은 서버가 만든 값(leaderstats/Attribute)을 `Changed`/`GetAttributeChangedSignal`로 읽기만 한다. 영상의 최대 EXP = 레벨 x 9(레벨 0이면 0 나눗셈 주의).

## 5. 클릭 "+1" 떠오르는 효과 (LocalScript)
```lua
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local function popup(gui, text)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Size = UDim2.fromScale(0.1, 0.08)
	label.Position = UDim2.fromScale(math.random(15, 85) / 100, math.random(20, 80) / 100)
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Text = text
	label.Parent = gui
	TweenService:Create(label, TweenInfo.new(0.6), {
		Position = label.Position - UDim2.fromScale(0, 0.08),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	Debris:AddItem(label, 0.6)
end
```
효과는 클라이언트, 점수 증가는 서버. 서버가 클릭 간격 쿨다운을 검사한다(클라이언트 debounce만으로는 무력).

## 6. 사망 화면 (로비 복귀 / 이어하기)
영상 구성: `DieGui > Frame > Main`(제목, 카운트다운 글자, CONTINUE, BACK TO LOBBY), 시간이 끝나면 로비로.
```lua
local gui = script.Parent -- DieGui: ResetOnSpawn = false, Enabled = false
local player = game:GetService("Players").LocalPlayer
local function onCharacter(character)
	gui.Enabled = false
	character:WaitForChild("Humanoid").Died:Once(function()
		gui.Enabled = true
	end)
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then onCharacter(player.Character) end
```
- 로비 이동: 버튼 → RemoteEvent → 서버가 `TeleportService:TeleportAsync`(pcall). 게시된 게임의 실제 클라이언트에서 테스트.
- 이어하기: `MarketplaceService:PromptProductPurchase`는 창만 띄운다. 지급은 서버 `ProcessReceipt`에서만. 가격과 받는 것을 버튼에 명시하고, 카운트다운으로 구매를 압박하지 않는다.

## 7. NPC/플레이어 대화창과 타이머
대화창 = Frame + 초상 ImageLabel(NPC는 업로드 이미지, 플레이어는 4번의 썸네일 API) + TextLabel.
영상의 10줄짜리 `wait(1)` 카운트다운은 반복문 하나로:
```lua
for n = 10, 1, -1 do
	label.Text = tostring(n)
	task.wait(1)
end
label.Visible = false
```
여러 명이 공유하는 타이머는 서버가 `workspace:SetAttribute("EndsAt", workspace:GetServerTimeNow() + 10)`처럼 끝 시각을 정하고 각 클라이언트가 남은 시간을 표시한다(보강). 영상은 인원이 많을 때 시작 대기를 5초 정도로 권한다.

## 8. 팀 선택 / 팀 전용 UI
Teams 서비스에 Team 추가(이름, `TeamColor`). 선택 버튼 색을 팀 색과 맞춘다. LocalScript에서 Team을 바꿔도 서버에 반영되지 않는다.
```lua
-- ServerScriptService, Script
local Teams = game:GetService("Teams")
local remote = game:GetService("ReplicatedStorage"):WaitForChild("ChooseTeam")
remote.OnServerEvent:Connect(function(player, teamName)
	if typeof(teamName) ~= "string" or not player.Neutral then return end
	local team = Teams:FindFirstChild(teamName)
	if team and team:IsA("Team") then
		player.Team = team
		player.Neutral = false
		player:LoadCharacterAsync()
	end
end)
```
`Neutral` 조건이 동작하려면 모든 Team의 `AutoAssignable`을 끈다(보강).
```lua
-- 특정 팀에게만 보이는 ScreenGui 안 LocalScript (ResetOnSpawn = false)
local Teams = game:GetService("Teams")
local player = game:GetService("Players").LocalPlayer
local gui = script.Parent
local function update() gui.Enabled = player.Team == Teams:FindFirstChild("Blue") end
player:GetPropertyChangedSignal("Team"):Connect(update)
update()
```

## 9. 선택/소환 메뉴 (자동차, 스테이지)
UI: 열기 버튼 + Main(이름, 설명, 미리보기 이미지, 이전/다음, 소환, 삭제). 항목 데이터는 ReplicatedStorage에 둔다(영상은 모델 자식 StringValue `Expl`, Decal; 모델 원본은 ServerStorage라 클라이언트가 못 읽으니 표시용 정보는 ModuleScript나 ReplicatedStorage에).
- 순환: `index = index % #list + 1`.
- 소환: 클라이언트는 **항목 이름만** 보내고, 서버가 ServerStorage 폴더에서 찾아 복제, 이전 차량 삭제, `PivotTo`로 캐릭터 앞에 배치, 쿨다운 적용.
- 스테이지 이동: 서버가 저장된 최고 스테이지 이하만 허용. 저장은 DataStore pcall, Studio 테스트는 Game Settings > Security의 API Services 필요.

## 10. 음악 켜기/끄기, 선곡
`SoundService/MusicFolder`에 Sound. 버튼은 LocalScript에서 SoundGroup 음량만 바꾼다(끄기 = 본인만).
```lua
local group = game:GetService("SoundService"):WaitForChild("Music") -- SoundGroup, 모든 곡의 SoundGroup에 지정
local on = true
script.Parent.Activated:Connect(function()
	on = not on
	group.Volume = if on then 1 else 0
	script.Parent.Text = if on then "노래 끄기" else "노래 켜기"
end)
```
영상의 `while wait()` 안에서 `Changed`를 매번 연결하는 방식은 연결이 쌓인다. 순차 재생은 `sound.Ended:Once(playNext)`. 음원은 사용 권한이 있는 것만 쓴다.

## 11. 킬로그
서버가 `humanoid.Died`에서 가해자·무기·거리를 계산해 `FireAllClients`, 각 클라이언트가 표시. 거리는 영상 기준 `(a - b).Magnitude / 5`를 m로 표기(임의 환산).
- 가해자 Character/Tool이 nil일 수 있으니 검사.
- GUI: `label.Text = msg; label.Visible = true`, 3초 후 숨김. 연속 킬이면 이전 타이머가 새 글을 지우므로 `task.cancel`.
- 채팅: `TextChatService.TextChannels.RBXGeneral:DisplaySystemMessage(msg)` (클라이언트).

## 12. 모바일 전용 버튼 (엎드리기 등)
```lua
local UserInputService = game:GetService("UserInputService")
script.Parent.Enabled = UserInputService.TouchEnabled -- ScreenGui 바로 아래 LocalScript
```
터치 노트북도 true다. 버튼 이미지를 상태에 따라 바꿔 ON/OFF를 보여 준다. 애니메이션은 `Humanoid.Animator:LoadAnimation`(영상 화면의 스크립트는 미확인), 서 있을 때 `WalkSpeed` 16으로 복구, 리스폰 시 트랙을 다시 로드한다(보강).
