---
name: roblox-obby-builder
description: "점프맵/타워/파쿠르 만들 때: 체크포인트, 스테이지 저장, 킬 파트, 차오르는 용암, 난이도, 스테이지 스킵 판매, 라운드 맵 투표. Roblox obby, tower, checkpoint, kill brick, lava, stage skip, map vote"
---
# 로블록스 점프맵·타워 제작

## 언제 쓰나
떨어지면 다시 도전하는 코스형 게임.
관련: `roblox-part-gimmicks`(움직이는 발판 등), `roblox-studio-basics`, `roblox-luau-scripting`, `roblox-gui-ui`, `roblox-data-progression`(저장), `roblox-monetization`(결제).
서버 코드 전체(스테이지 저장·선택·스킵, 라운드/투표)는 [reference.md](reference.md).

## 작업 순서
1. 콘셉트와 색 규칙을 먼저 정한다. 예: 안전 발판 회색, 죽는 파트 빨강 Neon, 체크포인트 초록. 구간 난이도도 색으로 알린다.
2. Baseplate 삭제(낙사형). 시작 위치에 `SpawnLocation` **1개**만 둔다(여러 개면 무작위 스폰). 회전시켜 진행 방향을 바라보게 한다.
3. 발판 하나를 만들고 `Ctrl+D`로 복제하며 배치. 전부 Anchor.
4. `Workspace.Checkpoints` 폴더에 파트 `0, 1, 2...` (0은 시작점), Anchored. 스테이지 사이에 둔다.
5. 죽는 파트에는 태그 `Kill`, 피해 파트에는 `Damage`.
6. 타워형: 반투명 벽(`Transparency` 0.7, `CastShadow` 끔)으로 둘러 위로 오른다. TrussPart, 가는 막대, 가짜 발판(`CanCollide = false`)을 섞는다. 꼭대기에 SurfaceGui + TextLabel 완주 표지.
7. 직접 완주하고, 친구·2인 테스트로 막히는 구간을 고친다.

### 난이도
- 새 기술(좁은 발판, 움직이는 발판, 사라지는 발판)은 안전한 곳에서 한 번 보여준 뒤 조합한다(보강).
- 너무 어려우면 금방 이탈하고, 너무 쉬우면 금방 끝난다. 중간 난이도에서 시작해 막히는 곳을 조정.
- 어려운 구간 앞에 체크포인트.
- 점프 거리는 기본값(WalkSpeed 16, JumpPower 50)으로 실제 뛰어 보고 정한다. 모바일 에뮬레이터로도 확인(보강).
- 서로 밀어 떨어뜨리는 것이 의도가 아니면 CollisionGroup으로 플레이어끼리 충돌을 끈다(보강). 붐비는 코스는 서버 인원을 작게(예: 7).
- 배경음·GUI·썸네일(16:9, 1280x720)·아이콘(512x512)까지 준비.

## 코드 패턴
서버 Script `src/server/Hazards.server.luau`:
```lua
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local function onTouch(tag, action)
	local function setup(part)
		part.Touched:Connect(function(hit)
			local character = hit:FindFirstAncestorOfClass("Model")
			local player = character and Players:GetPlayerFromCharacter(character)
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if player and humanoid and humanoid.Health > 0 then
				action(part, humanoid)
			end
		end)
	end
	for _, part in CollectionService:GetTagged(tag) do setup(part) end
	CollectionService:GetInstanceAddedSignal(tag):Connect(setup)
end

onTouch("Kill", function(_, humanoid)
	humanoid.Health = 0
end)

onTouch("Damage", function(part, humanoid)
	if humanoid:GetAttribute("Hurt") then return end -- 플레이어별 디바운스
	humanoid:SetAttribute("Hurt", true)
	humanoid:TakeDamage(part:GetAttribute("Damage") or 15) -- ForceField 중에는 무시됨
	task.wait(0.2)
	humanoid:SetAttribute("Hurt", nil)
end)
```
차오르는 용암(파트 `Workspace.Lava`, Anchored, `CanCollide = false`, Neon):
```lua
local Players = game:GetService("Players")
local lava = workspace:WaitForChild("Lava")
local startSize, startCFrame = lava.Size, lava.CFrame
local RISE, SPEED = 30, 2 -- studs, studs/초

while true do
	local height = 0
	lava.Size, lava.CFrame = startSize, startCFrame
	task.wait(5)
	while height < RISE do
		height = math.min(height + SPEED * task.wait(0.1), RISE)
		lava.Size = startSize + Vector3.new(0, height, 0)
		lava.CFrame = startCFrame + Vector3.new(0, height / 2, 0)
		local top = lava.Position.Y + lava.Size.Y / 2
		-- ponytail: 맵 전체를 덮는 용암 가정(높이만 판정). 부분 용암이면 XZ 범위도 검사
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if root and humanoid and root.Position.Y - 2 < top then
				humanoid.Health = 0
			end
		end
	end
	task.wait(3)
end
```
스폰 위치가 용암 시작 높이보다 충분히 위에 있어야 한다.

## 유료 스테이지 스킵
- Creator Dashboard에서 Developer Product를 만들고 ID를 서버 코드에 넣는다. 클라이언트는 버튼을 눌렀을 때만 `MarketplaceService:PromptProductPurchase(player, id)`.
- 지급은 서버의 `ProcessReceipt` **한 곳**에서, 저장이 성공한 뒤에만 `PurchaseGranted`. `PurchaseId`로 중복 지급을 막는다.
- 버튼에 무엇을 사는지와 가격을 분명히 쓴다. 죽을 때마다 팝업, 눌리기 쉬운 위치, 가짜 카운트다운 같은 구매 유도 금지. 마지막 스테이지에서는 숨긴다.
- 무료로도 완주할 수 있게 설계한다.

## 함정·자주 나는 오류
- SpawnLocation이 여러 개라 리스폰 위치가 뒤죽박죽.
- 체크포인트를 건너뛰어 밟아도 인정됨 → 서버에서 `현재 + 1`만 인정.
- `CharacterAdded` 직후 바로 옮기면 스폰 위치가 덮어씀 → `task.defer`.
- API Services가 꺼져 저장 실패. 로드 실패 상태에서 저장하면 진행도가 0으로 덮임.
- `ProcessReceipt`를 두 스크립트에서 설정하면 하나만 동작.
- 프리 "checkpoint/obby" 모델은 스크립트를 열어 백도어 점검.
- 확률형 보상을 넣으면 확률을 구매 전에 공개해야 한다.

## 영상 방식과 현재 방식
| 영상 방식 | 현재 방식 |
|---|---|
| `wait()` | `task.wait()` |
| 용암 원래 크기·좌표를 숫자로 하드코딩 | 시작할 때 `Size`/`CFrame` 저장 |
| 전역 디바운스 | 플레이어별 |
| ServerStorage ObjectValue + `MoveTo` 체크포인트 | leaderstats + DataStore + `PivotTo` |
| 저장 `pcall` 결과 확인 없이 `PurchaseGranted` | 저장 성공 확인, 실패 시 `NotProcessedYet` |
| `player.userId` / `SetAsync` | `UserId` / `UpdateAsync` |
| `WaitForChild(math.random(#Maps))` | `maps[math.random(#maps)]` |

## 검증
- 죽으면 마지막 체크포인트에서 부활. 앞 체크포인트를 건너뛰면 저장 안 됨.
- 게시 후 재접속해도 스테이지 유지.
- 용암이 오르고, 닿으면 죽고, 주기적으로 초기화.
- 결제는 Studio 테스트 구매로 1회 지급, 마지막 스테이지에서는 버튼 숨김.
- 처음부터 끝까지 무료로 완주 가능.

## 출처
✔ = 화면 캡처로 확인
- https://youtu.be/YfxMrp8hwqI ✔
- https://youtu.be/_UQb31vQqJ0 ✔
- https://youtu.be/1jGJBXI1k0o ✔
- https://youtu.be/7W7Dz1Moe0k ✔
- https://youtu.be/3lRt1ngOx_o ✔
- https://youtu.be/pnltIajNFDE ✔
- https://youtu.be/CcTzvy6cG-I ✔
- https://youtu.be/leQH8pqPg2Q ✔
- https://youtu.be/-PD1Lw6G_FU ✔
- https://youtu.be/xQ3NlvQ-DDg ✔
- https://youtu.be/Nvo-Lmahz30 ✔
- https://youtu.be/4JR72aNhPZQ
- https://youtu.be/7mdV3QeCsdU
- https://youtu.be/7t1LqBgpKsg
