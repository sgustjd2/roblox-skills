---
name: roblox-luau-scripting
description: "로블록스 스크립트 작성 기초. 익스플로러, Script/LocalScript/ModuleScript 배치, Luau 문법, 개체 찾기, leaderstats 리더보드, ProximityPrompt(E키 문·상점·GUI), PathfindingService NPC 순찰. Roblox Luau scripting, output 오류"
---
# 로블록스 Luau 스크립팅 기초

## 언제 쓰나
- 스크립트를 어느 서비스에 어떤 타입으로 넣을지 정할 때
- Luau 기초 문법, 개체 경로 작성, Output 오류 확인
- 리더보드, E키 상호작용, 길찾기 NPC의 최소 구현
- 관련: `roblox-studio-harness`(Rojo/Studio MCP 빌드·QA). 저장 설계, GUI 연출, 전투·몬스터 AI, 결제는 각 전용 스킬에서 다루고 여기서는 개념과 배치 위치만 본다.

## 작업 순서

### 1. 창 열기
Explorer, Properties, Output을 켠다(VIEW 탭, 새 UI는 Window 메뉴 (미확인: 버전별 위치 차이)). `print`와 빨간 오류는 Output에 나온다.

### 2. 서비스와 배치 위치
| 서비스 | 넣는 것 |
|---|---|
| Workspace | 화면에 보이는 파트·모델·SpawnLocation |
| ServerScriptService | 서버 Script (게임 규칙, 점수, 저장, 구매) |
| ServerStorage | 서버 전용 원본(지급 아이템, 맵 템플릿) (보강) |
| ReplicatedStorage | 서버·클라이언트 공용 ModuleScript, RemoteEvent |
| StarterPlayer > StarterPlayerScripts | 접속 때 한 번 도는 LocalScript (입력, 카메라) |
| StarterPlayer > StarterCharacterScripts | 캐릭터가 생길 때마다 도는 LocalScript |
| StarterGui | ScreenGui와 UI용 LocalScript |
| StarterPack | 시작 지급 Tool |
| Lighting / SoundService | 하늘·분위기 / 전역 사운드 |

Rojo(예시 프로젝트): `src/server/X.server.luau` → ServerScriptService.Server, `src/client/X.client.luau` → StarterPlayerScripts.Client, `src/shared` → ReplicatedStorage.Shared. 그 밖의 위치(Workspace 안 스크립트, StarterGui)는 `default.project.json`에 매핑이 없어 git에 남지 않는다.

### 3. 스크립트 종류
| 종류 | 실행 | 용도 | 판별 단서 |
|---|---|---|---|
| Script | 서버 | 모두가 공유하는 상태: 점수, 저장, 문, 상점, 블록 생성 | `PlayerAdded`, `DataStoreService` |
| LocalScript | 해당 플레이어 | 키보드·마우스, 카메라, UI | `LocalPlayer`, `UserInputService` |
| ModuleScript | `require`한 쪽 | 함수·설정 재사용 | `return` |

`Touched`는 LocalScript에서도 발생한다. 다만 결과가 모두에게 적용돼야 하면 서버에서 처리한다.

### 4. 개체 찾기
- 위에서 내려가기: Explorer의 계층을 점으로 잇는다. `game.Workspace.Part.SurfaceGui` (`workspace`로 줄여도 됨)
- 스크립트에서 올라가기: `script.Parent`가 한 단계 위. 형제 개체는 올라갔다 내려온다. `script.Parent.SurfaceGui`
- 서비스는 `game:GetService("Players")`로 가져온다.
- 클라이언트에서, 또는 늦게 생길 수 있는 개체는 `:WaitForChild("Name")`, 없을 수도 있는 개체는 `:FindFirstChild("Name")` 후 nil 검사 (보강).

## 코드 패턴

### Luau 문법 (어느 스크립트든)
```lua
local health = 20 -- 변수는 local. 문자열 "..."/'...', 불리언 true/false, 주석 --, 여러 줄 --[[ ]]
health += 5       -- 산술 + - * / // % ^ , 비교 == ~= < <= > >= , 논리 and or not

if health <= 0 then
	print("dead")
elseif health < 30 then
	print("low")
else
	print("ok")
end

for i = 1, 10 do print(i) end
while health < 100 do
	health += 10
	task.wait(1) -- 대기 없는 무한 루프는 "exhausted allowed execution time" 오류
end

local function add(a: number, b: number): number -- 선언만으로는 실행 안 됨, 호출해야 함
	return a + b
end
print(add(10, 40))
```

### 밟으면 죽는 파트 (파트 안 Script)
```lua
local part = script.Parent
part.Touched:Connect(function(hit)
	local humanoid = hit.Parent:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		humanoid.Health = 0 -- 데미지형이면 humanoid별 쿨타임 필수(Touched는 연속 발생)
	end
end)
```

### 달리기 (StarterCharacterScripts > LocalScript)
```lua
local UserInputService = game:GetService("UserInputService")
local humanoid = script.Parent:WaitForChild("Humanoid")
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.LeftShift then humanoid.WalkSpeed = 24 end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift then humanoid.WalkSpeed = 16 end
end)
```

### leaderstats (ServerScriptService > Script)
플레이어 아래 이름이 정확히 `leaderstats`인 Folder를 만들면 그 안의 값이 우상단 목록에 뜬다. 저장까지 필요하면 [reference.md](reference.md)의 DataStore 버전을 대신 쓴다(둘 다 넣지 않는다).
```lua
game:GetService("Players").PlayerAdded:Connect(function(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local coin = Instance.new("IntValue")
	coin.Name = "Coin"
	coin.Parent = stats
	stats.Parent = player
end)
```
킬 수: 무기가 피해를 줄 때 Humanoid에 `ObjectValue`("creator", Value=공격자)를 넣고, 서버가 `Humanoid.Died`에서 읽어 공격자의 `Kill`을 1 올린다. creator 태그를 넣는 무기가 없으면 오르지 않는다.

### ProximityPrompt 설정
파트(또는 Model, Attachment)의 ⊕ > ProximityPrompt. 주요 속성:
| 속성 | 뜻 |
|---|---|
| ActionText / ObjectText | 동작 문구("문 열기") / 위에 작게 붙는 대상 이름 |
| HoldDuration | 누르고 있어야 하는 초. 0이면 즉시 (예: 1) |
| KeyboardKeyCode | 기본 E |
| MaxActivationDistance | 보이는 거리(stud). 너무 크게 두지 않는다 |
| RequiresLineOfSight | 기본 true. 벽 뒤에서 안 뜨면 확인 |

`Triggered`는 서버 Script에서 받으면 첫 인자가 누른 Player다.

### 문 열기
준비: 문 파트 `EDoor`(ProximityPrompt 포함)와 경첩 위치에 길게 세운 `DoorPart`만 Model로 묶고, Model.PrimaryPart=`DoorPart`. 문틀 등 안 움직일 파트는 모델 밖. 모든 파트 Anchored. Model 안에 Script:
```lua
local TweenService = game:GetService("TweenService")
local model = script.Parent
local prompt = model.EDoor.ProximityPrompt
local closed = model:GetPivot()

local angle = Instance.new("NumberValue")
angle.Changed:Connect(function(deg)
	model:PivotTo(closed * CFrame.Angles(0, math.rad(deg), 0))
end)

local open, busy = false, false
prompt.Triggered:Connect(function()
	if busy then return end
	busy, open = true, not open
	prompt.ActionText = open and "문 닫기" or "문 열기"
	local tween = TweenService:Create(angle, TweenInfo.new(0.5), { Value = open and -150 or 0 })
	tween:Play()
	tween.Completed:Wait()
	busy = false
end)
```

### 아이템 상점 (파트 안 Script, 원본 Tool은 ServerStorage)
```lua
local ServerStorage = game:GetService("ServerStorage")
local PRICE = 1000
local ITEM = "ClassicSword"

script.Parent.ProximityPrompt.Triggered:Connect(function(player)
	local stats = player:FindFirstChild("leaderstats")
	local coin = stats and stats:FindFirstChild("Coin")
	local backpack = player:FindFirstChildOfClass("Backpack")
	local gear = player:FindFirstChild("StarterGear")
	if not (coin and backpack and gear) then return end
	if gear:FindFirstChild(ITEM) or coin.Value < PRICE then return end -- 중복 구매 방지(보강)
	coin.Value -= PRICE
	ServerStorage[ITEM]:Clone().Parent = backpack
	ServerStorage[ITEM]:Clone().Parent = gear -- 리스폰 후에도 유지
end)
```
`StarterGear`는 재접속하면 사라진다. 영구 소유는 구매 목록을 DataStore에 저장해야 한다 (보강).

### E키로 GUI 열기 (StarterPlayerScripts > LocalScript)
화면 UI는 각자 것이므로 클라이언트에서 처리한다. `ScreenGui(ResetOnSpawn=false, 이름 ShopGui) > Frame(Visible=false) > TextButton(Close)`.
```lua
local gui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("ShopGui")
local frame = gui:WaitForChild("Frame")
local prompt = workspace:WaitForChild("EPart"):WaitForChild("ProximityPrompt")
prompt.Triggered:Connect(function() frame.Visible = true end)
frame:WaitForChild("Close").Activated:Connect(function() frame.Visible = false end)
```
슬라이드 연출은 `TweenService:Create(frame, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Position = ... })`. GUI에서 사는 버튼은 RemoteEvent로 요청만 보내고 가격·잔액·거리는 서버가 검증한다 (보강).

### PathfindingService NPC
개념: 목적지만 주면 장애물을 피한 waypoint 목록을 계산한다. 왕복 순찰·추적·컷신 이동에 쓴다.
배치: NPC는 R15 모델(HumanoidRootPart, Anchored 해제) 안의 **Script**. 플레이어 캐릭터 자동 이동은 StarterCharacterScripts의 **LocalScript**. Workspace에 목적지 파트 `Start`, `Finish`(CanCollide 끔).
순찰 전체 코드와 `Costs`/`PathfindingModifier`는 [reference.md](reference.md).

| 파라미터 | 기본값 | 뜻 |
|---|---|---|
| AgentRadius | 2 | 장애물과의 최소 간격 |
| AgentHeight | 5 | 이보다 낮은 틈은 못 지나감 |
| AgentCanJump | true | 점프 허용 |
| Costs | 없음(모든 재질 1) | 낮을수록 선호, `math.huge`는 통행 불가 |

## 함정·자주 나는 오류
- 오류는 Output의 스크립트 이름:줄 번호를 눌러 이동한다. 함수·이벤트 끝의 `end)` 괄호를 빠뜨리기 쉽다.
- `LocalPlayer`는 서버 Script에서 nil. LocalScript는 Workspace의 일반 파트 안에서는 실행되지 않는다(캐릭터 안은 실행).
- `leaderstats` 철자·소문자가 다르면 목록에 안 뜬다. 값 이름(`Coin`/`Money`)은 저장·상점 코드와 같아야 한다.
- 문: 연타 잠금(busy)이 없으면 각도가 틀어진다. 모델에 문틀이 섞이면 같이 돈다.
- 상점: 가격 확인 전에 복제하지 않는다. 판매 원본을 ReplicatedStorage에 두면 클라이언트가 볼 수 있다.
- NPC: 파트가 Anchored면 안 움직인다. 발이 땅에 묻히면 살짝 올린다.
- Toolbox 무료 모델은 넣기 전 모든 Script를 펼쳐 `require(숫자)`, `getfenv`, `loadstring`, 알 수 없는 HttpService 호출을 확인한다.
- AI가 만든 코드는 이벤트 연결 누락(함수만 선언), `Touched` 쿨타임 누락이 잦다. 붙여 넣고 반드시 Play로 확인한다.

## 영상 방식과 현재 방식 차이
| 영상 방식 | 현재 방식 |
|---|---|
| `wait()` | `task.wait()` |
| `SetPrimaryPartCFrame` 반복 회전 | `PivotTo` + TweenService |
| `GuiObject:TweenPosition` | TweenService (이벤트 처리는 `Activated` 권장) |
| `game.Players` / `game.Workspace` | `game:GetService("Players")` / `workspace` |
| `Instance.new("IntValue")`를 leaderstats로 | `Folder` |
| 클라이언트·ReplicatedStorage에서 지급 원본 | ServerStorage, 서버에서 지급 |
| pcall 없는 GetAsync/SetAsync | pcall + 로드 실패 시 저장 금지 + BindToClose |
| Game Settings에서 API 서비스 켜기 | File > Experience Settings > Security > Enable Studio Access to API Services |
| developer.roblox.com 문서 | create.roblox.com/docs |

## 검증 (Studio Play)
- Output에 빨간 오류가 없다.
- leaderstats가 우상단에 뜬다. 문이 열리고 닫히며 연타해도 각도가 유지된다.
- 돈 부족 시 미지급, 충분 시 1회 차감·지급, 리스폰 후 아이템 유지.
- GUI가 E로 열리고 버튼으로 닫힌다.
- NPC가 벽을 돌아 두 지점을 왕복한다. Studio Settings > Physics/Navigation의 경로 표시는 (미확인).
- RemoteEvent·복제가 얽힌 것은 Test 탭의 2인 서버 테스트로 확인 (보강).

## 출처
✔ = 화면 확인. 2025 강좌(39n5r8e7Jfc, Bk8oA_ze_Ck)는 "점프맵 등 Studio 기초 → 개체 찾기 → 코드" 순서를 권한다.
- https://youtu.be/HcS9CBMp8Eo (QnA, 학습법 언급만)
- https://youtu.be/5u-CoCw3GUk (강좌 예고)
- https://youtu.be/I0Yh7SeSIxc
- https://youtu.be/yzRBO9SU93c ✔
- https://youtu.be/op7C3StjtaY ✔
- https://youtu.be/1LfUEpYdAJI
- https://youtu.be/LPu592ffg18
- https://youtu.be/rW-3QB5TQ2Y
- https://youtu.be/kZ7Be_LY_fI
- https://youtu.be/15Foh3NSHfw
- https://youtu.be/spXaFINUW7E
- https://youtu.be/yEkAXmUqB_0
- https://youtu.be/xNfZubc9dFk ✔
- https://youtu.be/75sxo1H8iQA ✔
- https://youtu.be/OVvqQBPOwJU ✔
- https://youtu.be/az5mXrUXhDc ✔
- https://youtu.be/txJDcXHTy_k ✔
- https://youtu.be/QsKO2Aqr9HQ ✔
- https://youtu.be/MFrCJ2UithQ (설명란 코드)
- https://youtu.be/TJcp9KfVRuA ✔
- https://youtu.be/hSACBewCWt0 ✔
- https://youtu.be/39n5r8e7Jfc
- https://youtu.be/Bk8oA_ze_Ck ✔
- https://youtu.be/8CeNn89C-t4
- 공식 확인(2026-12-22): https://create.roblox.com/docs/characters/pathfinding , https://create.roblox.com/docs/ui/proximity-prompts , https://create.roblox.com/docs/cloud-services/data-stores
