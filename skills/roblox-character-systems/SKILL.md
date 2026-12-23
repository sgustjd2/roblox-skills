---
name: roblox-character-systems
description: "로블록스 플레이어/캐릭터 설정: 이동속도, 점프(2단점프·점프금지), 쉬프트 달리기, 카메라, 캐릭터 크기, R6/R15, 팀, 스폰, 리스폰, 아이템·인벤토리, 버블챗, 어드민, 밴. WalkSpeed, JumpPower, Team, SpawnLocation, Tool, TextChatService"
---
# 로블록스 캐릭터·플레이어 시스템

## 언제 쓰나
이동/점프/달리기, 캐릭터 외형 설정, 팀·스폰·리스폰, 아이템(Tool) 지급, 채팅·어드민·밴을 만들거나 고칠 때.
관련: 점프맵 장애물·체크포인트, GUI, 수익화(게임패스), DataStore 스킬.
아이템·채팅·어드민·밴·충돌 상세 코드는 [reference.md](reference.md).

## 작업 순서 (Studio)

### 1. 기본값은 코드보다 속성으로
| 원하는 것 | 위치 | 값 |
|---|---|---|
| 걷기 속도 | `StarterPlayer.CharacterWalkSpeed` (또는 Game Settings > World) | 기본 16 |
| 점프 | `StarterPlayer.CharacterUseJumpPower` + `CharacterJumpPower` / `CharacterJumpHeight` | JumpPower 50, JumpHeight 약 7.2. 0이면 점프 불가 |
| 중력 | `Workspace.Gravity` | 196.2 |
| 리스폰 대기 | `Players.RespawnTime` | 초 단위 |
| 자동 스폰 끄기(탈락·관전) | `Players.CharacterAutoLoads = false` 후 서버에서 `LoadCharacterAsync()` | |
| 스폰 보호막 제거 | `SpawnLocation.Duration = 0` | 기본 10초 |
| R6/R15, 크기 범위, 애니메이션 팩 | Avatar Settings (File 메뉴 또는 Avatar 탭) | 점프맵은 애니메이션을 Standard로 통일 |
| 카메라 (보강) | `StarterPlayer.CameraMode`, `CameraMin/MaxZoomDistance`, `EnableMouseLockOption` | 방탈출 1인칭은 `LockFirstPerson` |

- R6: 파트 6개, 단순하고 파쿠르 조작감이 일정. R15: 관절이 많아 애니메이션 품질이 좋음. 게임 시작 전에 하나로 정한다(애니메이션·리그가 호환되지 않음).

### 2. 팀과 스폰
1. `Teams` 서비스에 `Team` 추가 → `Name`, `TeamColor`, `AutoAssignable` 설정. 이름과 색은 서로 무관하다.
2. 팀별 `SpawnLocation`: `Neutral = false`, `TeamColor`를 팀과 같게, `Anchored = true`. 밟아서 팀 변경은 `AllowTeamChangeOnTouch`.
3. 스폰을 여러 개 두면 그중 무작위. 캐릭터가 뒤를 보고 나오면 SpawnLocation을 180도 회전. 투명 스폰은 `Transparency = 1` + Decal 삭제.
4. 전원을 한 팀에서 시작: 그 팀만 `AutoAssignable = true`.
5. 리더보드 팀 순서: Teams의 자식을 밖으로 뺐다가 원하는 순서대로 다시 넣는다(엔진 보장 여부 미확인).

### 3. 아이템
| 대상 | 방법 |
|---|---|
| 전원, 리스폰 때마다 | Tool을 `StarterPack`에 넣기 (코드 없음) |
| 조건부 지급(게임패스, 특정 유저, 발판) | 원본은 `ServerStorage`, 서버에서 `Backpack`과 `StarterGear` 양쪽에 Clone |
| 이번 생만 | `Backpack`에만 |
| 버리기 금지 | `Tool.CanBeDropped = false` |
| 잡는 위치 | `GripPos` 등 Grip 속성 (플러그인으로 조정) |

Tool에는 `Handle` 파트가 필요(`RequiresHandle` 기본 true). Toolbox 결과가 ClassName `Tool`인지 확인한다.

## 코드 패턴
Rojo: 서버는 `src/server/*.server.luau`, 클라이언트는 `src/client/*.client.luau`(StarterPlayerScripts). 예시 프로젝트는 StarterCharacterScripts를 매핑하지 않으므로 `CharacterAdded`로 연결한다.

### 달리기 + 속도 발판 공존
영상은 쉬프트를 떼면 16으로 고정해서 속도 발판 효과가 사라진다. 서버는 기본 속도를 속성으로만 주고, `WalkSpeed`는 클라이언트 한 곳에서 계산한다(보강).

```lua
-- src/client/Sprint.client.luau
local Players = game:GetService("Players")
local ContextActionService = game:GetService("ContextActionService")
local StarterPlayer = game:GetService("StarterPlayer")
local player = Players.LocalPlayer
local sprinting = false

local function apply()
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = (player:GetAttribute("BaseSpeed") or StarterPlayer.CharacterWalkSpeed) * (sprinting and 1.8 or 1)
	end
end

-- 세 번째 인자 true: 모바일 버튼 자동 생성
ContextActionService:BindAction("Sprint", function(_, state)
	sprinting = state == Enum.UserInputState.Begin
	apply()
	return Enum.ContextActionResult.Pass
end, true, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3)

player.CharacterAdded:Connect(function(character)
	character:WaitForChild("Humanoid")
	apply()
end)
player:GetAttributeChangedSignal("BaseSpeed"):Connect(apply)
apply()
```
- 다른 키는 `Enum.KeyCode`만 바꾼다. 쉬프트락(`EnableMouseLockOption`)과 겹치면 끈다.
- 속도 발판(서버): 발판 `Touched`에서 `Players:GetPlayerFromCharacter(hit.Parent)`를 확인하고 `player:SetAttribute("BaseSpeed", 30)`.
- 클라이언트 속도는 조작 가능하다. 기록 경쟁 게임은 서버에서 구간 시간·이동 거리를 검사한다.

### 구간 점프 금지/강화 (서버, 파트 안 Script)
```lua
local Players = game:GetService("Players")
local JUMP_POWER = 0 -- 구간 값. 되돌리는 파트는 50

script.Parent.Touched:Connect(function(hit)
	local character = hit.Parent
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and Players:GetPlayerFromCharacter(character) then
		humanoid.UseJumpPower = true
		humanoid.JumpPower = JUMP_POWER
	end
end)
```
금지 구역은 뛰어넘지 못하게 판정 파트를 넉넉히 키우고 `Transparency = 1`, `CanCollide = false`.

### 2단 점프
```lua
-- src/client/DoubleJump.client.luau
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer

local function setup(character)
	local humanoid = character:WaitForChild("Humanoid")
	local ready, used = false, false
	humanoid.StateChanged:Connect(function(_, new)
		if new == Enum.HumanoidStateType.Freefall then
			task.delay(0.1, function() ready = true end)
		elseif new == Enum.HumanoidStateType.Landed then
			ready, used = false, false
		end
	end)
	local connection = UserInputService.JumpRequest:Connect(function()
		if ready and not used and humanoid:GetState() == Enum.HumanoidStateType.Freefall then
			used = true
			humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end)
	character.Destroying:Connect(function() connection:Disconnect() end)
	humanoid.Died:Connect(function() connection:Disconnect() end)
end

if player.Character then setup(player.Character) end
player.CharacterAdded:Connect(setup)
```
`used`는 착지할 때만 풀리므로 공중에서 한 번만 된다. 0.1초 지연은 첫 점프 입력이 곧바로 2단 점프로 처리되는 것을 막는다.

### 캐릭터 크기 (서버)
```lua
game:GetService("Players").PlayerAdded:Connect(function(player)
	player.CharacterAppearanceLoaded:Connect(function(character)
		character:ScaleTo(0.5) -- R6/R15 모두 (보강)
	end)
end)
```
영상 방식(Humanoid의 `HeadScale`, `BodyHeightScale`, `BodyWidthScale`, `BodyDepthScale` NumberValue 변경)은 R15 전용이며 부위별 비율 조절이 필요할 때만 쓴다.

### 달리기·점프 모션 교체
1. Avatar 탭 > Rig Builder로 게임과 같은 리그(R6 또는 R15) 생성 → Animation Editor에서 제작(반복은 Loop 켜기) → Publish to Roblox → Asset ID 복사. 게임 소유자(개인/그룹)와 같은 계정으로 올려야 재생된다.
2. 영상 방식: Play 중 캐릭터의 `Animate` 스크립트를 복사해 `StarterCharacterScripts`에 붙이고 `walk`, `jump` 아래 `AnimationId` 교체.
3. Rojo 방식(보강): `CharacterAdded`에서 `character:WaitForChild("Animate")` 아래 `run.RunAnim`, `walk.WalkAnim`, `jump.JumpAnim`의 `AnimationId`를 바꾼다. 빠른 속도에서는 `run`이 재생되므로 함께 바꾼다.

## 함정·자주 나는 오류
- `Touched`는 NPC·파트에도 반응하고 여러 번 발생한다. `GetPlayerFromCharacter` nil 검사와 debounce(플레이어별)를 둔다. 영상의 전역 debounce 하나는 다른 플레이어까지 막는다.
- `JumpPower`를 바꿔도 안 먹으면 `UseJumpPower`가 false(JumpHeight 사용 중).
- 보호막(ForceField)은 `TakeDamage`만 막는다. `Health = 0` 킬파트는 그대로 죽는다.
- `RespawnTime`을 큰 값으로 넣어 "부활 불가"를 만들지 말고 `CharacterAutoLoads = false`를 쓴다.
- Backpack에만 준 아이템은 죽으면 사라진다. StarterGear에도 넣거나 `CharacterAdded`마다 다시 지급.
- 중복 지급 검사는 `Backpack`, `StarterGear`, 손에 든 상태(Character) 세 곳을 모두 본다.
- Workspace에 놓인 Tool은 Handle에 닿기만 해도 주워진다. 클릭 획득만 원하면 reference.md 참고.
- Toolbox 모델·아이템·어드민 로더는 삽입 직후 모든 Script를 열어 `require(숫자)`, `getfenv`, `HttpService`, 모르는 유저 이름/ID를 점검한다(백도어).
- 확률로 주는 아이템을 Robux(직접 또는 Robux로 산 재화)로 팔면 확률을 공개해야 한다. 기만적인 구매 유도 금지.

## 영상 방식과 현재 방식 차이
| 영상 방식 | 현재 방식 |
|---|---|
| `wait`, `:connect` | `task.wait`/`task.delay`, `:Connect` |
| LocalScript가 `WalkSpeed`를 30/16으로 직접 고정 | 기본 속도 속성 + 한 곳에서 계산, ContextActionService(모바일 대응) |
| `Chat > ClientChatModules > ChatSettings` 수정, 구 채팅 | 레거시 채팅은 2025년 지원 종료. `TextChatService` |
| `PhysicsService:CreateCollisionGroup`, `SetPartCollisionGroup` | `RegisterCollisionGroup`, `BasePart.CollisionGroup` |
| DataStore `true` 저장 후 접속 시 Kick으로 밴 | `Players:BanAsync` / `UnbanAsync` |
| `IsInGroup`, `LoadCharacter` | `IsInGroupAsync`(pcall), `LoadCharacterAsync` |
| `plr.TeamColor = BrickColor.new(..)`, `wait(3)` 우회 | `player.Team = Teams.이름` 또는 `AutoAssignable` |
| 닉네임(`plr.Name`)으로 특정 유저 판정 | `player.UserId` (이름은 바뀔 수 있음) |
| LocalScript에서 팀 문 `CanCollide = false` | 서버 CollisionGroup (reference.md) |
| Game Settings > Avatar | Avatar Settings 창 (구 항목도 호환용으로 안내됨) |
| Toolbox 속도/트램펄린 파트(`Configuration` 안 `Speed`, `BounceSpeed`) | Anchored 파트 `AssemblyLinearVelocity`(컨베이어), 클라이언트에서 루트 속도 부여(트램펄린) |

## 검증 (Studio Play)
- Test 탭에서 Local Server 2명 이상으로 실행한다(팀 문, 충돌, 채팅 확인).
- 달리기: 쉬프트 누름/뗌, 리스폰 후에도 동작, 속도 발판 뒤에도 유지, 모바일 에뮬레이터 버튼.
- 점프: 금지 구역에서 0, 해제 파트에서 복구, 2단 점프는 착지당 1회.
- 팀/스폰: 팀 색과 같은 스폰에서 나오는지, 보호막 시간, 리스폰 시간.
- 아이템: 지급 → 사망 → 유지/소멸이 의도대로인지, 중복 지급 없는지, Backspace로 안 버려지는지.
- Output에 빨간 오류가 없는지. BanAsync·그룹·게임패스는 게시한 게임에서 확인.

## 출처
✔는 화면 확인. 채널 @YellotStudio, 형식 `https://youtu.be/<ID>`.
- 이동·점프·달리기: [QVaYoaEEvX4](https://youtu.be/QVaYoaEEvX4), [H1QyO5uezyE](https://youtu.be/H1QyO5uezyE), [cxCCH6DSZ9s](https://youtu.be/cxCCH6DSZ9s) ✔, [tf-NYhA2fKI](https://youtu.be/tf-NYhA2fKI), [LOsMNMLrkRw](https://youtu.be/LOsMNMLrkRw), [Nvo-Lmahz30](https://youtu.be/Nvo-Lmahz30) ✔, [i94O-WQVf6A](https://youtu.be/i94O-WQVf6A) ✔
- 캐릭터: [wq9cStlMKF0](https://youtu.be/wq9cStlMKF0) ✔, [gf6UfhiWAY0](https://youtu.be/gf6UfhiWAY0) ✔, [5ch04Xvdlio](https://youtu.be/5ch04Xvdlio), [4g8gZUD5CC4](https://youtu.be/4g8gZUD5CC4)
- 스폰·리스폰: [IA7zn2ZOi-k](https://youtu.be/IA7zn2ZOi-k) ✔, [AHRgHy36EtU](https://youtu.be/AHRgHy36EtU) ✔, [leQH8pqPg2Q](https://youtu.be/leQH8pqPg2Q), [7W7Dz1Moe0k](https://youtu.be/7W7Dz1Moe0k), [0nGIRa4EAuo](https://youtu.be/0nGIRa4EAuo), [OCvl0-N5Mto](https://youtu.be/OCvl0-N5Mto), [A-6wb-Q2R-4](https://youtu.be/A-6wb-Q2R-4)
- 팀: [RdQxj8kZWRw](https://youtu.be/RdQxj8kZWRw), [sOmPjVcPP_I](https://youtu.be/sOmPjVcPP_I) ✔, [7uMCTV-0Thc](https://youtu.be/7uMCTV-0Thc), [JVuDf8kfFEo](https://youtu.be/JVuDf8kfFEo), [LIAn2VJa3ro](https://youtu.be/LIAn2VJa3ro), [ac4tbsZJxKs](https://youtu.be/ac4tbsZJxKs), [nLwyq1Xb7yU](https://youtu.be/nLwyq1Xb7yU), [hepnPfZgzyM](https://youtu.be/hepnPfZgzyM), [yF0hXrK9QyQ](https://youtu.be/yF0hXrK9QyQ)
- 아이템: [KEK4zDpAJEg](https://youtu.be/KEK4zDpAJEg) ✔, [O76V7KqaEok](https://youtu.be/O76V7KqaEok), [o3GdignxXqY](https://youtu.be/o3GdignxXqY), [aytNQQK_5Hw](https://youtu.be/aytNQQK_5Hw), [3GVwVkcANdk](https://youtu.be/3GVwVkcANdk), [4A_h06NpfEk](https://youtu.be/4A_h06NpfEk), [1BVmavEnCBk](https://youtu.be/1BVmavEnCBk), [qZ4r-Gh9YKY](https://youtu.be/qZ4r-Gh9YKY), [_Y1u1FHspIw](https://youtu.be/_Y1u1FHspIw) ✔, [osuyrqpMAds](https://youtu.be/osuyrqpMAds)
- 채팅·어드민·밴: [p_z8YXtjrPI](https://youtu.be/p_z8YXtjrPI) ✔, [Fa19u8Yu2co](https://youtu.be/Fa19u8Yu2co) ✔, [hFbhpKZsrg0](https://youtu.be/hFbhpKZsrg0), [pJOO-exJUBo](https://youtu.be/pJOO-exJUBo) ✔, [ZlX2KqP-kJU](https://youtu.be/ZlX2KqP-kJU) ✔, [NZGn1aDKzzc](https://youtu.be/NZGn1aDKzzc) ✔, [9p13hnwHP7w](https://youtu.be/9p13hnwHP7w), [Ppq7Ip0k3iM](https://youtu.be/Ppq7Ip0k3iM)
- 공식 문서(2026-12-22 확인): [Players](https://create.roblox.com/docs/reference/engine/classes/Players), [Player](https://create.roblox.com/docs/reference/engine/classes/Player), [TextChatCommand 예제](https://create.roblox.com/docs/chat/examples/custom-text-chat-commands), [Avatar Settings](https://create.roblox.com/docs/studio/avatar-settings)
