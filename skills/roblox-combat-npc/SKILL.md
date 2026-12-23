---
name: roblox-combat-npc
description: "로블록스 전투·NPC 제작: 몬스터 리그, 좀비, 추적·배회 AI, Pathfinding, 칼·총·스킬, 데미지, 킬파트, 체력바·네임태그, 팀킬 방지, 킬로그, 확률 드랍, 펫. keywords: monster, mob AI, combat, weapon tool, health bar, loot drop, pet follow"
---

# 로블록스 전투·NPC

## 언제 쓰나
- 몬스터/NPC 만들기, 무기·스킬, 대미지·체력·체력바, 드랍, 펫 작업.
- 화면 UI 꾸미기는 `roblox-gui-ui`, 스크립트 배치·Luau 기초·단순 순찰은 `roblox-luau-scripting`.
- 코드(무기, 스킬, 드랍, 펫, 체력바, 킬로그 등)는 [reference.md](reference.md).

Rojo 배치: 서버 Script = `src/server/*.server.luau`, LocalScript = `src/client/*.client.luau`, 공용 설정 = `src/shared/*.luau`. 모델·Tool·리모트는 Studio(ServerStorage/ReplicatedStorage)에 두거나 코드로 만든다.

## 작업 순서

### 1. 몬스터 리그
1. Avatar 탭 > Rig Builder로 R15 또는 R6 더미 생성. (영상: Plugins 탭 > Build Rig, 현재 메뉴 위치는 Studio 버전에 따라 다름)
2. 특정 아바타 외형: Command Bar에서 `game.Players:CreateHumanoidModelFromUserId(id).Parent = workspace` (보강. 영상은 Load Character 플러그인). 타인 아바타를 그대로 적으로 쓰지 않는다 (보강).
3. 장식 파츠: 몸에 살짝 겹치게 배치 > WeldConstraint(Model 탭 > Create > WeldConstraint) > 리그 Model 안으로 이동. 여러 파츠는 Union으로 합칠 수 있다. 장식 파츠는 `Anchored=false, CanCollide=false, Massless=true` (보강).
4. 옷: 리그에 Shirt/Pants를 넣는다. 얼굴: Head의 `face` Decal 교체. 헤어: Accessory를 Model에 넣으면 자동 착용(안 맞는 것은 교체). 이펙트: 파츠에 Fire/ParticleEmitter. 손 무기: Tool을 Model에 넣으면 손에 든다.
5. 모델 이름을 정하고 **HumanoidRootPart 포함 전부 Anchored=false**. 몸체 관절(Motor6D)에는 WeldConstraint를 덧대지 않는다.
6. `ServerStorage/Mobs/<이름>`에 템플릿 보관. Attribute: `Damage=10`, `AttackCooldown=1`, `DetectRange=30`, `WanderRange=10`, `WanderWait=2`, `RespawnTime=3`, `MaxHealth=100`.
7. 걷기 애니메이션: 게시 후 ID를 모델 안 Animation `WalkAnimation`에 넣는다. 게임 소유자(개인/그룹)와 애니메이션 소유자가 같아야 재생된다 (보강).
8. 스폰 위치: `Workspace/MobSpawns` 폴더에 투명 Part(Anchored, CanCollide=false). 파트 이름 = 템플릿 이름.

영상의 조절값 예: Damage 10, 공격 쿨타임 1초, 탐지 10, 배회 10, 대기 2초, 리스폰 3초. 플레이어 기본 체력 100, 속도 16. 탐지 10은 매우 좁으니 맵에 맞게 늘린다.

### 2. 플레이어 스탯·체력
| 목적 | 방법 |
|---|---|
| 속도/점프/체력 | 서버에서 `CharacterAdded` 후 `WalkSpeed=16`, `UseJumpPower=true; JumpPower=50`(또는 `JumpHeight`), `MaxHealth` 먼저, `Health` 나중 |
| 자동 회복 끄기 | `StarterPlayer/StarterCharacterScripts`에 **이름이 `Health`인 빈 Script** (대소문자 정확히) |
| 즉사 파트 | `Health = 0` |
| 지속 피해 | `TakeDamage(10)` + **플레이어별** 0.2초 디바운스 |
| 회복 파트 | `Health += n` (MaxHealth에서 자동 제한) + 플레이어별 디바운스 |

`TakeDamage`는 ForceField(스폰 보호)를 존중하고, `Health` 직접 대입은 무시한다.

### 3. 근접 무기
1. 파트로 칼 모델 제작(Material=Metal). 손잡이 파트 이름은 반드시 `Handle`.
2. 나머지 파트를 Handle에 WeldConstraint, 전부 `Anchored=false, CanCollide=false`.
3. `Tool` 안에 Handle과 파츠를 넣고 `StarterPack`에 배치. 쥐는 각도는 Tool의 `GripForward/GripPos/GripRight/GripUp` (Tool Grip Editor 플러그인).
4. 애니메이션: Animation Editor > 리그에 칼을 붙여 제작. Priority = **Action**. 시작·끝 자세는 팔을 든 90도(들고 있는 자세)에 맞춘다. 게시 후 ID를 Tool의 `Animation` 객체에.
5. 반짝임: Handle에 ParticleEmitter(Color, Size 시퀀스, Lifetime, Rate).
6. 검격 잔상: Handle의 칼끝과 밑동에 Attachment 2개 > Trail 추가 > `Attachment0/1` 지정 > Color 시퀀스, Lifetime, Transparency.

### 4. 원거리 스킬 (메테오·번개·레이저·손·파이어볼)
- 구조: Tool(`Handle`에 Sound) + LocalScript(조준 위치만 전송) + 서버 Script(쿨타임·거리 검증, 이펙트 생성, 피해). 이펙트 원본은 `ReplicatedStorage/Skill`, 생성물은 `Workspace/SkillPart`.
- 설정값: 이펙트 이름, 사운드 2종(발사/폭발), CoolTime 5, Damage 20(연사형 10), 피해 간격, 삭제 시간 0.2~3초, 생성 높이(메테오 +100, 번개 +23).
- 바닥에 즉시 찍는 형(손)은 회피가 안 되므로 대미지를 낮춘다.

### 5. 총 키트 (무료 모델)
| 키트 | 적용·설정 위치 (화면 미확인, 자막 기준) |
|---|---|
| ACS 2.0.1 | ReplicatedStorage의 ACS 엔진 > GameRules > Config: 팀킬, 점프 쿨타임·파워, 래그돌, 체력 GUI, 플레이어 목록, 걷기 12/달리기 24, 낙하 피해, UserId 블랙리스트 |
| Carbon Engine(CE) | 플러그인 설치 > Script Injection 권한 허용 > Install. Game Settings > Avatar를 R6로(자막이 불명확, 미확인). 각 총 Tool의 설정 스크립트에서 탄약·대미지(머리 별도)·연사 속도 |

- 가져오기 전에 `require(숫자ID)`, `getfenv`, `loadstring`, `HttpService`, 난독화 문자열, 키트와 무관한 Script를 검색한다(백도어). 키트의 RemoteEvent가 대미지를 클라이언트 값 그대로 받는지도 확인한다 (보강).

### 6. 드랍·펫·RPG
- 드랍: 아이템 Tool은 `ServerStorage/Drops/<몬스터 레벨>`에 두고 처치 시 서버가 가중치 추첨. 영상의 가중치는 합이 100이 아니어도 되므로, 화면에 표시하는 확률은 `가중치/합계`로 계산한다.
- 펫: 뽑기대(Egg) 가격 + 등급별 확률 + 펫 모델(Anchored=false, CanCollide=false, 이름·등급 BillboardGui, 코인 배수 값). 모듈 하나(`PetsModule`)에 데이터를 모으고, 착용은 서버가 소유 여부를 확인한 뒤 캐릭터를 따라오게 한다. 착용/가방 칸 확장은 게임패스.
- 뽑기·키·리롤에 Robux(또는 Robux로 산 재화)가 쓰이면 **유료 랜덤 아이템 정책** 적용: 구매 전 모든 결과의 확률(합 100%) 표시, `PolicyService:GetPolicyInfoForPlayerAsync`의 `ArePaidRandomItemsRestricted`가 true면 구매 차단 또는 대체 수단. https://create.roblox.com/docs/production/monetization/paid-random-items (확인 2026-12-22, 검색 요약 기준)
- 스탯 포인트(Speed/Coin/Power/HP Boost): 레벨업 때 Point 지급, 올리기 버튼은 RemoteEvent로 스탯 이름만 보내고 서버가 이름 허용목록·포인트·최대치(100) 확인. 속도는 한 번에 0.01~0.2처럼 작게. 저장은 pcall DataStore.

### 7. 대량 NPC
영상 실험(좀비 1마리 = 파트 15개, 스크립트 5개): 500마리까지는 약간의 지연, 1000마리부터 심한 지연, 5000마리는 조작 불가. PC 한 대 결과이므로 모바일은 훨씬 낮게 잡는다.
- 몬스터마다 스크립트를 넣지 말고 **서버 스크립트 하나**가 전부 관리(아래 코드).
- 동시 활성 수 상한(수십 마리부터 측정, 보강), 플레이어가 없는 구역은 스폰 중지, StreamingEnabled 사용.

## 코드 패턴: 몬스터 AI (배회·추적·공격·리스폰)
`ServerScriptService/Server/MobController` (Script, Rojo `src/server/MobController.server.luau`)

```lua
local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local ServerStorage = game:GetService("ServerStorage")

local TICK = 0.25
local ATTACK_RANGE = 5

local function nearestTarget(origin: Vector3, range: number)
	local best, bestDist = nil, range
	for _, player in Players:GetPlayers() do -- workspace 전체를 훑지 않는다
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = hum and hum.RootPart
		if root and hum.Health > 0 then
			local d = (root.Position - origin).Magnitude
			if d < bestDist then
				best, bestDist = char, d
			end
		end
	end
	return best, bestDist
end

local function chase(mob: Model, hum: Humanoid, target: Model)
	local root, goal = hum.RootPart, target.PrimaryPart
	if not (root and goal) then return end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { mob, target }
	if not workspace:Raycast(root.Position, goal.Position - root.Position, params) then
		hum:MoveTo(goal.Position) -- 시야가 뚫려 있으면 직진
		return
	end
	local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5 })
	local ok = pcall(path.ComputeAsync, path, root.Position, goal.Position)
	if ok and path.Status == Enum.PathStatus.Success then
		local point = path:GetWaypoints()[2]
		if point then
			if point.Action == Enum.PathWaypointAction.Jump then hum.Jump = true end
			hum:MoveTo(point.Position)
		end
	end
end

local function run(spawnPart: BasePart)
	local template = ServerStorage.Mobs:FindFirstChild(spawnPart.Name)
	if not template then return warn("몬스터 템플릿 없음", spawnPart.Name) end

	while spawnPart.Parent do
		local mob = template:Clone()
		local hum = mob:FindFirstChildOfClass("Humanoid")
		hum.MaxHealth = mob:GetAttribute("MaxHealth") or 100
		hum.Health = hum.MaxHealth
		mob:PivotTo(spawnPart.CFrame + Vector3.yAxis * 3)
		mob.Parent = workspace
		hum.RootPart:SetNetworkOwner(nil) -- 서버가 물리 소유

		local animation = mob:FindFirstChild("WalkAnimation")
		if animation then
			local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
			local track = animator:LoadAnimation(animation)
			track.Looped = true
			hum.Running:Connect(function(speed)
				if speed > 0.5 then
					if not track.IsPlaying then track:Play() end
				else
					track:Stop()
				end
			end)
		end

		local nextAttack, nextWander = 0, 0
		while hum.Health > 0 and mob.Parent do
			local target, dist = nearestTarget(mob:GetPivot().Position, mob:GetAttribute("DetectRange") or 30)
			if target then
				if dist > ATTACK_RANGE then
					chase(mob, hum, target)
				elseif os.clock() >= nextAttack then
					nextAttack = os.clock() + (mob:GetAttribute("AttackCooldown") or 1)
					target.Humanoid:TakeDamage(mob:GetAttribute("Damage") or 10)
				end
			elseif os.clock() >= nextWander then
				nextWander = os.clock() + 2 + (mob:GetAttribute("WanderWait") or 2)
				local r = mob:GetAttribute("WanderRange") or 10
				hum:MoveTo(spawnPart.Position + Vector3.new(math.random(-r, r), 0, math.random(-r, r)))
			end
			task.wait(TICK)
		end

		task.wait(mob:GetAttribute("RespawnTime") or 3)
		mob:Destroy()
	end
end

for _, spawnPart in workspace:WaitForChild("MobSpawns"):GetChildren() do
	task.spawn(run, spawnPart)
end
```

리그에는 `PrimaryPart`(HumanoidRootPart)가 지정돼 있어야 한다. 처치 보상·드랍은 무기 쪽 `damage()`(reference.md)에서 처리한다.

### NPC 대화·이벤트 등장
- 대화: 영상은 Head/Part 안의 `Dialog` + 중첩 `DialogChoice`(InitialPrompt, GoodbyeDialog, Purpose, UserDialog, ResponseDialog). 새 작업은 `ProximityPrompt` + 자체 ScreenGui를 권장 (보강).
- 연출용 좀비: 템플릿을 `ServerStorage`에 두고 **서버가** 시작 시점에 Clone, 제한 시간 후 `Destroy`. 타이머 표시는 클라이언트, 판정은 서버.

## 함정·자주 나는 오류
- 몬스터가 안 움직임: Anchored 파트 존재, `WalkSpeed=0`, HumanoidRootPart 없음, 장식 파츠가 바닥에 걸림.
- 몬스터가 죽으며 흩어져 복사본이 이상함: 살아 있는 모델이 아니라 **템플릿에서** Clone한다.
- 영상 코드는 `script.Parent.mob`처럼 Humanoid 이름을 바꿔 참조한다. 이름에 의존하지 말고 `FindFirstChildOfClass("Humanoid")`. 이름을 바꾸면 `FindFirstChild("Humanoid")`를 쓰는 무기 스크립트가 못 맞힌다.
- `Touched` 대미지는 파트마다 연결하면 중복·누락이 생긴다. 거리/영역 판정을 쓴다.
- `Activated` 안에서 `Touched:Connect`를 하면 클릭할 때마다 연결이 쌓인다(영상 칼 스크립트의 결함). 휘두르지 않아도 닿으면 피해가 들어간다.
- 전역 디바운스 하나를 쓰면 한 명이 맞는 동안 다른 사람은 무적이 된다. 대상별로 둔다.
- 클라이언트가 보낸 좌표·대상·대미지를 믿지 않는다.
- Tool이 안 들림: `Handle` 이름 오타, 또는 `RequiresHandle`인데 Handle 없음. 칼이 캐릭터를 밀면 CanCollide 해제 누락.
- 총 키트·무료 모델은 백도어 점검 후 사용.

## 영상 방식과 현재 방식 차이
| 영상 방식 | 현재 방식 |
|---|---|
| `wait`, `:connect`, `:Remove()`, `findFirstChild`, `children()` | `task.wait`, `:Connect`, `:Destroy()`, `FindFirstChild`, `GetChildren()` |
| `Humanoid:LoadAnimation` | `Animator:LoadAnimation` |
| 몬스터당 Damage/Monster/Position/Respawn 스크립트 | 서버 스크립트 하나 + Attribute |
| workspace 전체에서 Humanoid 탐색 | `Players:GetPlayers()` |
| 펫 `BodyPosition` + `BodyGyro` | `AlignPosition` + `AlignOrientation` |
| `SetCore("ChatMakeSystemMessage")` | `TextChatService` 채널의 `DisplaySystemMessage` |
| Humanoid `creator` 태그 | Attribute(`LastAttacker` = UserId) |
| 이펙트·드랍 원본을 전부 ReplicatedStorage, 좀비를 Lighting에 | 비공개 원본은 ServerStorage |
| 체력바를 0.2초 루프로 갱신 | `HealthChanged` 이벤트 |
| Toolbox 팀킬 방지 스크립트 | 무기의 서버 판정에서 Team 비교 |
| `Dialog` 객체 | ProximityPrompt + 커스텀 UI (Dialog의 공식 deprecated 여부는 미확인) |

## 검증 (Studio Play, Test > Clients and Servers 2명)
- 몬스터가 배회 > 접근 시 추적 > 벽을 돌아옴 > 근접 시 1초마다 10 피해 > 이탈 시 복귀 > 사망 3초 후 스폰 위치에 1마리만 재생성.
- 칼: 클릭할 때만 피해, 연타해도 쿨타임 유지, 상대 화면에도 애니메이션 보임, 같은 팀 피해 없음, 자기 피해 없음.
- 스킬: 쿨타임 중 재발동 불가, 사거리 밖 요청 무시, 이펙트가 삭제됨.
- 체력바가 피해·회복·리스폰에 맞게 갱신, 킬로그가 모든 클라이언트에 1회 표시.
- 드랍을 반복해 분포가 표시 확률과 비슷한지, 펫 착용·해제·리스폰 후 추종 확인.
- Output에 에러 없음. MicroProfiler/Server Stats로 최대 몬스터 수 부하 확인.

## 출처
✔ = 화면 캡처로 확인. 옐롯(YellotStudio) 채널.
- ✔ https://youtu.be/o3UbYTKSnJM 몬스터 외형
- ✔ https://youtu.be/oj2-gCrIN6Y 몬스터 AI·공격·리스폰
- ✔ https://youtu.be/qBsDOC2tFwk 칼 아이템
- ✔ https://youtu.be/AIWuYq_ZU_E 스킬
- ✔ https://youtu.be/A_vh4wYpIeM 확률 드랍
- ✔ https://youtu.be/7qxysMwI1m8 펫
- ✔ https://youtu.be/Q3WyY5qynQ4 스탯 부스트
- ✔ https://youtu.be/8NtDEcDZbgk 네임태그
- ✔ https://youtu.be/rqTeQZUknOw 머리 위 체력바
- ✔ https://youtu.be/gxpGeVH_uGk 플레이어 기본값
- ✔ https://youtu.be/_bSV8K3kbao 자동 회복 끄기
- https://youtu.be/xq3wFJbS3Oc 화면 체력바
- https://youtu.be/_6x-B9EuhAA 회복 블록
- https://youtu.be/3lRt1ngOx_o 킬파트
- https://youtu.be/jgFoV9OCWvo 카운트다운 좀비
- https://youtu.be/VKzayWa_6ds NPC 대화
- https://youtu.be/DbYpzcBLHgg 팀킬 방지
- https://youtu.be/m5MA9_anmGA 킬로그
- https://youtu.be/f40obRebDXc ACS 설정
- https://youtu.be/jCb_47kyqdY CE 총 키트
- https://youtu.be/7hDKSHzmre0 , https://youtu.be/aiY_zZvGue4 좀비 5000마리
- (보강) https://create.roblox.com/docs/characters/pathfinding (확인 2026-12-22)

코드는 영상 기법을 바탕으로 새로 작성했고 Studio에서 실행해 보지 않았다.
