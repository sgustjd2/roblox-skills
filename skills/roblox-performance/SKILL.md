---
name: roblox-performance
description: "로블록스 최적화: 렉, 프레임 드랍, 메모리, 튕김, 로딩 느림, 모바일 끊김을 측정하고 고칠 때. MicroProfiler, StreamingEnabled, draw call, CollisionFidelity, RenderFidelity, CastShadow, BulkMoveTo, 네트워크"
---
# 성능 측정과 최적화

## 언제 쓰나
렉·튕김·긴 로딩을 고치거나 출시 전 모바일 성능을 점검할 때. 이펙트 자체 제작은 `roblox-vfx`, 조명 분위기는 `roblox-atmosphere-audio`, 메시 임포트는 `roblox-3d-assets`, NPC 로직은 `roblox-combat-npc`.

**원칙**: 측정 → 원인 1개 → 수정 1개 → 같은 조건으로 재측정. 수치 없이 "빨라졌다"고 보고하지 않는다. 미리 하는 미세 최적화는 하지 않는다.

## 1. 측정

### 기준값
| 항목 | 목표 | 근거 |
|---|---|---|
| 클라이언트 프레임 | 16.67ms(60fps) 이하 | 공식 |
| 서버 Heartbeat | 초당 60에 가깝게 | 공식 |
| 한 시점의 드로우콜 / 삼각형 | 약 500 / 50만 이하 | Roblox 직원 권장 예산(2024년 중반), 절대 한도 아님 |
| 평상시 수신량 | 약 50KB/s 이하 | 영상의 경험 기준 |
| 클라이언트 크래시율 | 2~3%를 넘으면 조사 | 공식 |

저사양 기기에서 Roblox가 쓸 수 있는 메모리는 1.3GB 정도인 경우가 많다(Roblox Creators 영상).

### 도구
| 볼 것 | 여는 법 |
|---|---|
| 메모리, 서버 상태 | Developer Console `F9` → Memory(Client/Server), Server Jobs |
| 드로우콜·삼각형 | 클라이언트 `Shift+F2`, Studio `Ctrl+Shift+F2` |
| 네트워크 수신량 | 클라이언트 `Shift+F3`, Studio `Ctrl+Shift+F3` |
| 프레임 안에서 무엇이 오래 걸리나 | MicroProfiler `Ctrl+F6`(다른 공식 페이지에는 `Ctrl+Alt+F6`), 멈춤 `Ctrl+P` |
| 휴대폰 | 게임 설정에서 MicroProfiler 켬 → 같은 네트워크의 PC 브라우저로 표시된 IP:포트 접속 |
| 출시 후 | Creator Dashboard의 Performance(프레임, 메모리, 크래시율을 기기별로) |

### 절차
1. 느린 장소와 행동을 고정한다(예: 방 입장 후 문 쪽 보기, 30초).
2. **Studio가 아닌 실제 클라이언트**에서 잰다. Studio는 서버와 클라이언트를 함께 돌려 메모리가 크게 나오고, 기기 에뮬레이터는 UI 확인용이다. 그래픽 품질은 수동 최고로 고정한다(자동이면 품질이 내려가 문제가 숨는다). 저사양 폰에서도 잰다.
3. 프레임, 드로우콜, 메모리(PlaceMemory 하위), 수신 KB/s를 적는다.
4. MicroProfiler에서 튀는 프레임을 골라 원인을 분류한다. 막대 색: **주황** = 스크립트·물리·애니메이션 쪽, **파랑** = 렌더링, **빨강** = GPU 대기.
5. 아래 표에서 해당 항목만 고치고 1~3을 반복한다.

| 증상 | 확인할 태그·항목 | 볼 곳 |
|---|---|---|
| 스크립트 | `RunService.PreRender`, `RunService.Heartbeat`, 직접 붙인 라벨 | 6절 |
| 물리 | `physicsStepped`, `worldStep` | 3절 |
| 캐릭터·NPC | `stepHumanoid`, `stepAnimation`, `updateInvalidatedFastClusters`(4ms 초과 주의) | 5절 |
| 렌더링·그림자 | `Prepare and Perform`, `ShadowMapSystem`, `LightGridCPU` | 2절 |
| 네트워크 | `ProcessPackets` | 7절 |
| 메모리 | `GraphicsTexture`, `GraphicsMeshParts`, `PhysicsParts`, `Sounds`, `LuaHeap` | 3·4절 |

## 2. 렌더링
- **같은 메시는 같은 MeshId로**. 메시 내용, `SurfaceAppearance`/텍스처, 재질이 같으면 한 번에 그린다. 차 바퀴 4개나 나무를 통째로 임포트하면 똑같은 모양이 서로 다른 ID가 된다. 하나만 남기고 복제·회전해 쓴다. 바위도 4~5종을 회전·크기 변경해 재사용.
- `MeshPart.RenderFidelity` = Automatic(기본) 또는 Performance. Precise는 피한다.
- `CastShadow` 끄기: 작은 소품, 움직이는 파트, 벽에 붙은 것. 필요 없는 조명은 `Light.Shadows` 끄고 `Range`를 줄인다. 움직이는 큰 조명은 매번 다시 계산하므로 비싸다.
- 투명 면(데칼, 유리, 파티클)을 여러 겹 쌓지 않는다.
- 가려진 물체는 엔진이 자동으로 그리지 않는다(오클루전 컬링). 단 파티클·빔·트레일·캐릭터는 제외된다는 측정이 있다(Crusherfire 2025, 현재 동작 미확인). 멀면 직접 끈다(아래 코드).
- 저사양용 설정 버튼으로 `Lighting.GlobalShadows = false`를 클라이언트에서 적용할 수 있다.

## 3. 충돌·물리
- `CollisionFidelity`: 작은 소품·충돌 없는 메시는 **Box**, 둥글거나 세모난 것은 **Hull**, 안쪽이 필요한 것만 Default. `PreciseConvexDecomposition`은 드물게. 복잡한 문틀은 메시 충돌을 끄고 투명 파트 몇 개로 충돌을 직접 만든다. (모양에 따라 Precise가 Default보다 조각이 적을 수도 있으니 비교한다.)
- Studio 뷰포트 우상단 설정에서 Collision Fidelity 표시를 켜면 복잡한 충돌이 색 조각으로 보인다.
- 장식 파트: `CanCollide`, `CanTouch`, `CanQuery` 모두 끔. `CanQuery`는 Raycast·마우스 선택에 쓰이는 파트면 켜 둔다.
- 움직일 필요가 없으면 `Anchored`. 제약·용접 수를 줄인다.
- `PhysicsSteppingMethod`는 Default가 현재 Adaptive로 동작한다. Fixed(240Hz)로 되어 있으면 바꾼다.

## 4. 메모리
- **텍스처**: 1024는 512의 4배, 256의 16배. 대부분 512 이하, 작은 이미지는 256 이하. 파일 압축이나 알파 제거는 효과가 거의 없다. PBR 한 세트는 해상도를 똑같이 맞춘다(섞으면 큰 쪽으로 확대된다). 트림 시트로 여러 메시가 공유한다.
- **소리**: 쓰지 않는 `Sound`를 `SoundService`에 쌓지 않는다. ID만 코드에 두고 필요할 때 만들고 끝나면 제거한다. `AudioPlayer`는 `AutoLoad`를 끈다. 짧은 소리를 한 파일로 합치는 것은 오히려 나쁘다. 변형은 `PlaybackSpeed`·효과로.
- **ReplicatedStorage**: 안 쓰는 맵·대형 모델은 `ServerStorage`로 옮긴다. ReplicatedStorage 내용은 모든 클라이언트가 접속 때 받는다.
- **누수**: `Workspace.PlayerCharacterDestroyBehavior = Enabled`. 플레이어별 테이블은 `PlayerRemoving`에서 비운다. `LuaHeap`, `InstanceCount`가 계속 오르면 누수를 의심한다.

## 5. 캐릭터·NPC
- 서 있기만 하는 NPC: `Humanoid` 대신 `AnimationController` + `Animator`. Humanoid가 꼭 필요하면 `EvaluateStateMachine`을 끈다.
- 걷기만 하는 NPC: `SetStateEnabled(Enum.HumanoidStateType.Climbing, false)`처럼 안 쓰는 상태를 끈다.
- NPC는 플레이어 근처에서만 만들고 재사용한다. `ClientAnimatorThrottling = Enabled`로 먼 애니메이션을 줄인다.

## 6. 스크립트
- 매 프레임 코드(`PreRender`, `Heartbeat`)는 카메라처럼 꼭 필요한 것만. 나머지는 이벤트나 0.2~1초 간격으로. `GetDescendants()`와 다수 Raycast를 매 프레임 돌리지 않는다.
- 의심 구간에 `debug.profilebegin("이름")` / `debug.profileend()`를 붙인다. 사이에 `task.wait` 같은 yield를 넣지 않는다.
- 한 번에 큰 작업은 `task.wait()`로 여러 프레임에 나눈다.

## 7. 네트워크
- 트윈·회전·장식 움직임·VFX는 서버에서 돌리지 않는다. 서버는 상태만 보내고 클라이언트가 그린다.
- 바뀔 때만, 필요한 값만 보낸다. 자주 보내고 놓쳐도 되는 연출은 `UnreliableRemoteEvent`, 대량 위치 데이터는 `buffer`(필요가 측정된 뒤).
- 고정 안 된 물리 조립체 수가 수신량을 좌우한다. 판정·보상은 계속 서버 권한이다.

## 8. StreamingEnabled
새 Studio 플레이스는 기본 켜짐. 스크립트로 바꿀 수 없고 Workspace 속성(또는 Rojo 프로젝트 파일)으로 정한다.

| 속성 | 값 | 뜻 |
|---|---|---|
| `StreamingMinRadius` | 64(기본 유지) | 최우선으로 불러오는 반경 |
| `StreamingTargetRadius` | 1024에서 시작해 낮춰 봄 | 불러올 최대 반경. 반드시 Min보다 크게 |
| `StreamOutBehavior` | Opportunistic | 반경 밖을 내보낸다. LowMemory는 메모리가 부족할 때만 |
| `ModelStreamingBehavior` | Improved | 모델도 필요할 때 전송 |
| `StreamingIntegrityMode` | PauseOutsideLoadedArea | 안 불러온 곳에 들어가면 일시정지(바닥으로 떨어짐 방지) |

모델별 `ModelStreamingMode`: **Atomic**(통째로 들어옴, 퍼즐 장치·문), **Persistent**(항상 있음, 꼭 필요한 소수만). 순간이동 전에는 서버에서 `player:RequestStreamAroundAsync(위치)`를 pcall로 부른다.

클라이언트 코드 주의: `workspace`의 물체가 nil일 수 있다. 즉시 찾기 대신 `CollectionService` 태그의 추가/제거 신호로 연결하고, 나갔다 들어오면 로컬에서 바꾼 속성이 초기화될 수 있으니 서버 상태(Attribute)로 다시 맞춘다.

## 코드 패턴

### 점검 스크립트: Studio Command Bar에 붙여 실행 (읽기만 함)
```lua
local bySize, count = {}, { parts = 0, precise = 0, shadowSmall = 0, unanchored = 0, fx = 0 }
for _, d in workspace:GetDescendants() do
	if d:IsA("BasePart") and not d:IsA("Terrain") then
		count.parts += 1
		if not d.Anchored then count.unanchored += 1 end
		if d.CastShadow and math.max(d.Size.X, d.Size.Y, d.Size.Z) < 2 then count.shadowSmall += 1 end
	end
	if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") then count.fx += 1 end
	if d:IsA("MeshPart") then
		if d.CollisionFidelity == Enum.CollisionFidelity.PreciseConvexDecomposition then count.precise += 1 end
		local s = d.MeshSize
		local key = string.format("%.2f,%.2f,%.2f", s.X, s.Y, s.Z)
		bySize[key] = bySize[key] or {}
		bySize[key][d.MeshId] = d:GetFullName()
	end
end
print(count)
for key, ids in bySize do
	local names = {}
	for _, name in ids do table.insert(names, name) end
	if #names > 1 then print("같은 메시를 중복 임포트한 의심:", key, names) end
end
```
원본 크기가 같은데 ID가 다르면 후보로 뽑는다. 모양은 눈으로 확인한 뒤 교체한다.

### 먼 이펙트·조명 끄기: `src/client` LocalScript
항상 켜 두는 장식에만 `CollectionService` 태그 `CullByDistance`를 단다(스크립트로 켜고 끄는 효과에는 달지 않는다).
```lua
local CollectionService = game:GetService("CollectionService")
local MAX_DISTANCE = 120

while true do
	local camera = workspace.CurrentCamera
	for _, item in CollectionService:GetTagged("CullByDistance") do
		local parent = item.Parent
		local position = parent
			and (parent:IsA("Attachment") and parent.WorldPosition or parent:IsA("BasePart") and parent.Position)
		if camera and position then
			local near = (camera.CFrame.Position - position).Magnitude < MAX_DISTANCE
			if item.Enabled ~= near then
				item.Enabled = near
			end
		end
	end
	task.wait(0.5) -- 전체 순회. 태그가 수천 개가 되면 구역별로 나눈다
end
```

### 많은 파트를 매 프레임 회전: `src/client` LocalScript
서버는 고정 파트를 배치만 하고 클라이언트가 같은 서버 시각으로 계산하므로 전송량이 없다.
```lua
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local base: { [BasePart]: CFrame } = {}

local function add(part) base[part] = part.CFrame end
CollectionService:GetInstanceAddedSignal("Spinner"):Connect(add)
CollectionService:GetInstanceRemovedSignal("Spinner"):Connect(function(part) base[part] = nil end)
for _, part in CollectionService:GetTagged("Spinner") do add(part) end

RunService.Heartbeat:Connect(function()
	debug.profilebegin("SpinnerUpdate")
	local angle = (workspace:GetServerTimeNow() % 4) / 4 * 2 * math.pi -- 4초에 한 바퀴
	local parts, cframes = {}, {}
	for part, origin in base do
		table.insert(parts, part)
		table.insert(cframes, origin * CFrame.Angles(0, angle, 0))
	end
	workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	debug.profileend()
end)
```
영상 측정에서는 개별 CFrame 0.49ms → BulkMoveTo 약 0.36ms → `FireCFrameChanged` 0.255ms. 몇 개뿐이면 그냥 `CFrame`을 넣는다(공식 문서도 병목일 때만 쓰라고 한다).

## 함정·자주 나는 오류
- `StreamingMinRadius`를 500 이상으로 올리면 입장이 느려지고 저사양이 튕긴다. Target과 같게 두면 우선순위가 사라진다.
- 전부 Persistent로 두면 스트리밍을 끈 것과 같다.
- `CanTouch`를 끄면 `Touched`가, `CanQuery`를 끄면 Raycast·`ClickDetector` 선택이 안 될 수 있다. 기믹 파트는 제외한다.
- Box 충돌을 큰 바위·계단에 쓰면 공중에 뜬 것처럼 걷는다.
- "렉 제거" 무료 모델·플러그인은 필요 없다. 스크립트가 들어 있으면 백도어를 의심한다.

## 영상 방식과 현재 방식 차이
| 영상 방식 | 현재 방식 |
|---|---|
| `Lighting.Technology`를 ShadowMap/Compatibility로 | `LightingStyle` + `PrioritizeLightingQuality` (`roblox-atmosphere-audio`) |
| `StreamingIntegrityMode = MinimumRadiusPause` | 공식 권장은 PauseOutsideLoadedArea |
| `PhysicsSteppingMethod`를 Adaptive로 직접 변경 | Default가 이미 Adaptive |
| `RenderStepped` | `PreRender` |
| 모든 메시 RenderFidelity Performance | Automatic 기본, 티 안 나는 것만 Performance |
| `CanQuery`는 끌 필요 없음(2022) | 공식은 충돌 불필요 파트의 세 속성을 모두 끄라고 안내 |

추가 옵션(공식, 미검증): `Model.LevelOfDetail = SLIM`, `Workspace.EnableSLIMAvatars`로 먼 모델·아바타를 가볍게 그린다.

## 검증
- 수정 전후를 같은 위치·같은 기기·같은 품질로 표에 적는다: 프레임 ms, 드로우콜, 삼각형, 클라이언트 메모리, 수신 KB/s.
- 스트리밍을 켰다면 방 끝에서 끝까지 이동, 순간이동, 리스폰 후 퍼즐 상태와 상호작용이 그대로인지 2명으로 확인한다.
- 10회 입장·퇴장 또는 리스폰 뒤 서버 `LuaHeap`·`InstanceCount`가 계속 오르지 않는다.
- 실제 휴대폰 확인을 못 했으면 "모바일 미확인"이라고 적는다.

## 출처 (✔ = 화면 확인)
- ✔ Crusherfire, Your Roblox Game LAGS https://youtu.be/YWyJHwynM1M
- Roblox Creators, How to optimize performance (자막만, 영상 다운로드 403) https://youtu.be/VDO_amtWfDw
- ✔ Roblox Creators, Minimize client memory usage https://youtu.be/OCUZKJJR-TE
- ✔ ROBLOX-THANOS, How To Use StreamingEnabled https://youtu.be/cZz9BHR43gs
- ✔ SmartyRBX, How to OPTIMIZE Your Roblox Game https://youtu.be/mk6iVm95D0U
- ✔ Reincarnation, How to OPTIMIZE your ROBLOX game (자막 없음, 화면 12장으로 확인) https://youtu.be/BiSmIKBFuF0
- 공식 (2026-12-22 확인): https://create.roblox.com/docs/performance-optimization/identify , https://create.roblox.com/docs/performance-optimization/improve , https://create.roblox.com/docs/performance-optimization/microprofiler , https://create.roblox.com/docs/workspace/streaming , https://create.roblox.com/docs/reference/engine/classes/Workspace , https://create.roblox.com/docs/reference/engine/classes/WorldRoot
