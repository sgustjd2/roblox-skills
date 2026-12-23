---
name: roblox-story-horror
description: "스토리·공포 게임 연출: NPC 대화창(타이핑), 비공개 서버/파트 텔레포트, 컷신 카메라, 1인칭, 점프스케어, 도어즈류 방 생성·옷장 숨기·몬스터. dialogue, TeleportAsync, cutscene, first person, jumpscare, Doors"
---
# 스토리·공포 게임

## 언제 쓰나
로비→스토리 서버 이동, 대사 연출, 컷신, 1인칭 공포, 도어즈류 방 이어붙이기.
조명·음향은 `roblox-atmosphere-audio`, ProximityPrompt 문·NPC 순찰은 `roblox-luau-scripting`, 몬스터 리그·추적 AI는 `roblox-combat-npc`, 화면 UI는 `roblox-gui-ui`, 게시·연령 등급은 `roblox-publishing`.

Rojo: 서버 로직 `src/server`, 카메라·대화창 `src/client`, 설정·모듈 `src/shared`. `RemoteEvent`는 `ReplicatedStorage`에 둔다(Studio에서 만들거나 서버에서 생성).

공포 연출 원칙: 피·잔혹 묘사는 콘텐츠 등급에 영향을 준다. 갑작스러운 점멸은 초당 3회 이하, 큰 소리는 설정에서 줄일 수 있게 한다 (보강).

## 작업 순서 (Studio)
1. **맵 분리**: 로비 플레이스 + 스토리 플레이스. Asset Manager(Places) 또는 `File > Publish As > Add as a new place`로 추가하고 Place ID 복사. 같은 게임(universe) 안이면 별도 보안 설정 없이 이동 가능.
2. **로비 탑승 구역**: 벽 3면의 방/버스 + 투명 `Zone` 파트 + 인원·남은 시간 SurfaceGui + 나가기 버튼.
3. **1인칭**: `StarterPlayer.CameraMode = LockFirstPerson`(또는 `CameraMaxZoomDistance = 0.5`; LockFirstPerson은 마우스가 중앙 고정).
4. **대화창**: `ScreenGui > Frame(AnchorPoint 0.5,1, 하단) > ImageLabel(초상) + TextLabel(TextScaled)`. Scale 단위로 크기를 잡고 `UIAspectRatioConstraint` 추가.
5. **컷신 지점**: `Workspace.CutPoints`에 투명·Anchored·CanCollide 해제 파트 `C1, C2, C3`. 파트의 앞면 방향이 카메라 시선.
6. **방 모듈(도어즈류)**: 방마다 `Model`, PrimaryPart 지정, 투명 파트 `Entrance`/`Exit`(둘 다 진행 방향을 바라봄). `ServerStorage.Rooms.Common/Special`에 보관.

## 코드 패턴

### 비공개 서버 텔레포트 — `src/server` Script
```lua
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")

local STORY_PLACE_ID = 0 -- 실제 Place ID
local MAX, COUNTDOWN = 4, 10
local zone = workspace.Lobby.Zone

local function playersInZone(): { Player }
	local found, seen = {}, {}
	for _, part in workspace:GetPartsInPart(zone) do
		local player = Players:GetPlayerFromCharacter(part.Parent)
		if player and not seen[player] and #found < MAX then
			seen[player] = true
			table.insert(found, player)
		end
	end
	return found
end

local left = COUNTDOWN
while true do
	task.wait(1)
	local group = playersInZone()
	left = if #group > 0 then left - 1 else COUNTDOWN
	if left <= 0 then
		local options = Instance.new("TeleportOptions")
		options.ReservedServerId = game:GetService("HttpService"):GenerateGUID(false)
		local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, STORY_PLACE_ID, group, options)
		if not ok then
			warn("텔레포트 실패:", err)
		end
		left = COUNTDOWN
	end
end
```
나가기 버튼은 RemoteEvent → 서버에서 그 플레이어를 로비 바깥 지점으로 `PivotTo`. 실패 재시도는 `TeleportService.TeleportInitFailed` (보강).

### 파트 밟으면 전원 이동 — 서버에서만
```lua
local Players = game:GetService("Players")
local trigger, goal = workspace.TeleportTrigger, workspace.TeleportGoal
local busy = false

trigger.Touched:Connect(function(hit)
	if busy or not Players:GetPlayerFromCharacter(hit.Parent) then
		return
	end
	busy = true
	for i, player in Players:GetPlayers() do
		local character = player.Character
		if character then
			character:PivotTo(goal.CFrame + Vector3.new((i - 1) * 3, 3, 0)) -- 겹침 방지
		end
	end
	task.wait(3)
	busy = false
end)
```

### NPC 대화창(타이핑) — `src/client` ModuleScript
```lua
local Dialogue = {}

function Dialogue.play(frame: Frame, lines: { { text: string, image: string? } })
	local label = frame.TextLabel
	frame.Visible = true
	for _, line in lines do
		if line.image then
			frame.ImageLabel.Image = line.image
		end
		label.Text = line.text
		label.MaxVisibleGraphemes = 0
		local total = 0
		for _ in utf8.graphemes(line.text) do
			total += 1
		end
		for i = 1, total do
			label.MaxVisibleGraphemes = i
			task.wait(0.04)
		end
		task.wait(2)
	end
	frame.Visible = false
end

return Dialogue
```
**한글은 `string.sub(text, 1, i)`로 자르면 깨진다**(UTF-8 3바이트). `MaxVisibleGraphemes`를 쓴다. 대사는 테이블 하나에 모으고 함수를 줄마다 복붙하지 않는다.
초상: `Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size180x180)`를 pcall로 호출.

### 컷신 카메라 — `src/client`
```lua
local TweenService = game:GetService("TweenService")
local camera = workspace.CurrentCamera

local function cutscene(points: { BasePart }, seconds: number)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = points[1].CFrame
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	for i = 2, #points do
		local tween = TweenService:Create(camera, info, { CFrame = points[i].CFrame })
		tween:Play()
		tween.Completed:Wait()
	end
	camera.CameraType = Enum.CameraType.Custom -- 반드시 복구
end
```
StreamingEnabled면 컷신 지점이 클라이언트에 없을 수 있다 → 지점을 담은 Model의 `ModelStreamingMode = Persistent` (보강). 컷신 중 사망·리스폰해도 `CameraType`이 복구되는지 확인.

### 시간/이벤트 아이템 지급 — 서버 타이머로
```lua
local Players = game:GetService("Players")
local item = game:GetService("ServerStorage").StoryItem

task.delay(30, function() -- 대사 종료 등 서버가 아는 시점
	for _, player in Players:GetPlayers() do
		local backpack = player:FindFirstChildOfClass("Backpack")
		if backpack then
			item:Clone().Parent = backpack -- 플레이어마다 복제
		end
	end
end)
```
클라이언트가 "아이템 줘" RemoteEvent를 보내는 구조는 금지(누구나 호출 가능). 꼭 필요하면 서버에서 진행 단계·중복 지급을 검사한다.

### 점프스케어 (보강: 영상은 "따로 적용"만 언급) — `src/client`
서버가 `JumpScare:FireClient(player)` → 클라이언트가 전체 화면 `ImageLabel`(ScreenGui `IgnoreGuiInset = true`)을 0.6초 표시 + `Sound:Play()` 후 제거. 사망 처리(`Humanoid.Health = 0`)는 서버에서.

### 도어즈류 방 이어붙이기 — `src/server`
```lua
local ServerStorage = game:GetService("ServerStorage")
local common = ServerStorage.Rooms.Common:GetChildren()
local special = ServerStorage.Rooms.Special -- 고정 번호 방: 이름 "50", "52", "100"

local function spawnRoom(number: number, previousExit: BasePart): Model
	local template = special:FindFirstChild(tostring(number)) or common[math.random(#common)]
	local room = template:Clone()
	local offset = room:GetPivot():ToObjectSpace(room.Entrance.CFrame)
	room:PivotTo(previousExit.CFrame * offset:Inverse())
	assert((room.Entrance.Position - previousExit.Position).Magnitude < 0.1, "방 연결 오류")
	room.Name = string.format("Room%03d", number)
	room:SetAttribute("Number", number)
	room.Parent = workspace.Rooms
	return room
end
```
한 번에 다 만들지 말고 문이 열릴 때 다음 방을 만들고 3~4칸 뒤 방을 `Destroy` (보강). 같은 일반 방이 연속되지 않게 직전 템플릿을 제외한다.

### 도어즈류 구성 요소 (영상 구성 + 구현 지침)
| 요소 | 구현 |
|---|---|
| 잠긴 문·열쇠 | `ProximityPrompt.HoldDuration` 1초. 서버가 캐릭터의 열쇠 Tool/Attribute 확인 후 TweenService로 문 열기 |
| 아이템 강조·안내 | `Highlight`, `BillboardGui` |
| 옷장 숨기 | Prompt → 서버가 `character:SetAttribute("Hidden", true)`, 위치 고정; 다시 누르면 해제 |
| 러시형(복도 돌진) | 다음 문 열 때 확률로: 전등 깜빡임 → 방 경로를 따라 모델 Tween → 서버가 거리 안 + `Hidden ~= true`면 피해 → 불 끄기 |
| 아이즈형(보면 피해) | 클라이언트가 `camera:WorldToViewportPoint`로 화면 안 판정 → 0.2초마다 피해. 조작 가능하므로 서버는 거리·속도 제한만 신뢰 |
| 추격전 | 트리거 파트 → 컷신 → 몬스터 이동 |
| 순찰형 보스+책 찾기 | 순찰 경로 파트 + PathfindingService; 책 다수 배치 후 서버가 랜덤 N개만 남김, 암호 자물쇠 정답은 서버 검증 |
| 손전등·속도 아이템 | SpotLight Tool; 속도 버프는 서버에서 `WalkSpeed` 변경 후 `task.delay`로 복구 |
| 분위기 | 어두운 Lighting(Realistic) + 전등 PointLight + 창문 번개 |

## 함정·자주 나는 오류
- 클라이언트 LocalScript로 **다른 플레이어**를 옮겨도 서버에 반영되지 않는다. 이동은 서버에서.
- 텔레포트는 Studio Play에서 제대로 검증되지 않는다. 게시 후 실제 클라이언트에서, 2인 이상으로 확인.
- `TeleportData`는 클라이언트가 조작할 수 있다. 재화·진행도는 DataStore(pcall).
- 서버 스크립트가 StarterGui의 UI를 직접 바꿀 수 없다. RemoteEvent로 클라이언트에 알린다.
- Toolbox 몬스터·방 모델은 스크립트/`require(ID)`를 열어 백도어를 지운다.
- 유명 게임(도어즈 등)을 그대로 복제한 맵·이름·캐릭터는 공개하지 않는다. 영상 제작자도 똑같아서 공개할 수 없다고 말한다. 구조만 참고하고 고유 설정·자산을 쓴다.
- 예시 프로젝트의 시나리오(역사 소재)는 사실과 창작을 구분해 표시한다.

## 영상 방식과 현재 방식 차이
| 영상 방식 | 현재 방식 |
|---|---|
| `TeleportService:Teleport`, 옛 버스 무료 모델 | `TeleportAsync` + `TeleportOptions`(서버), 직접 만든 로직 |
| Game Settings > Security의 타 게임 텔레포트 허용 | `File > Experience Settings > Security > Allow Third Party Teleports`(남의 게임으로 갈 때만 필요) |
| `wait()`, `:connect`, `:remove()` | `task.wait`, `:Connect`, `:Destroy()` |
| `HumanoidRootPart.CFrame =` | `character:PivotTo()` |
| `string.sub` 타이핑, 줄마다 함수 복붙 | `MaxVisibleGraphemes` + 대사 테이블 |
| 아이템 원본을 Lighting에 보관, 클라이언트 요청으로 지급 | ServerStorage + 서버 타이머 |
| 클라이언트에서 전원 CFrame 변경 | 서버에서 PivotTo |
| `wait(Time)` 후 다음 Tween | `tween.Completed:Wait()` |

## 검증 (Studio Play / 게시 후)
- 게시 후 2계정: 탑승 → 카운트다운 → 같은 예약 서버 도착, 다른 조와 분리.
- 대화: 한글이 깨지지 않고 한 글자씩, 모바일 비율에서 잘림 없음.
- 컷신 후 카메라·조작 복구.
- 방 20개 연속 생성 시 틈·겹침·assert 오류 없음.
- 옷장 안/밖에서 러시 피해가 반대로 적용.
- 아이템 지급이 인원 수만큼, 1회만.

## 출처 (✔ = 화면 확인)
- ✔ 텔레포트 3가지 https://youtu.be/TBCloIG0J7g
- ✔ 로비→비공개 서버 https://youtu.be/930vROApeGY
- ✔ NPC 대화 GUI https://youtu.be/dUo_L0yobZI
- ✔ 시간에 아이템 지급(화면에 컷신 카메라 코드 포함) https://youtu.be/8r_xao97z2c
- ✔ 전원 텔레포트 https://youtu.be/Rw5cbXgGW8A
- ✔ 1인칭 https://youtu.be/Z7ymE7yKQ6E
- ✔ 도어즈 만들기 https://youtu.be/cxSrXAxjBEY
- ✔ 도어즈 쇼츠 https://youtu.be/wF5FC5n7ugY
- ✔ 도어즈 티저(배치 장면만) https://youtu.be/LCuWu81iocM
- 도어즈 티저 2(내용 없음) https://youtu.be/j_WVKwjtmSc
- 공식 (2026-12-22 확인): https://create.roblox.com/docs/projects/teleport
