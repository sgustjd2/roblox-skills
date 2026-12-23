---
name: roblox-tycoon-simulator
description: "로블록스 타이쿤·시뮬레이터 제작: 드로퍼, 컨베이어, 수집기, 구매 버튼, 해금 순서, 타이쿤 소유, 클릭 수집·판매 루프, 가방 용량, 업그레이드, 구역 해금, 가격 밸런스. keywords: tycoon, dropper, upgrader, simulator, clicker, sell, economy balance"
---
# 타이쿤과 시뮬레이터

## 언제 쓰나
- 타이쿤: 내 땅에서 드로퍼가 돈을 만들고, 버튼을 밟아 시설을 늘린다. 이 문서.
- 시뮬레이터: 클릭으로 모으고, 팔고, 도구·가방을 사고, 구역을 연다. [reference.md](reference.md)
- 관련: `roblox-data-progression`(PlayerData 저장, 환생), `roblox-part-gimmicks`(컨베이어), `roblox-gui-ui`(상점 화면), `roblox-monetization`(게임패스·상품), `roblox-placement-system`(위치를 플레이어가 고르는 경우), `roblox-security`.

## 작업 순서 (Studio)
1. `Workspace.Tycoons` 폴더 안에 Model `Tycoon`:
```
Tycoon (Model)
├ Base            바닥 Part, PrimaryPart
├ Door            소유 문 Part + SurfaceGui > TextLabel
├ Collector       컨베이어 끝의 Part (드롭을 돈으로)
├ CashButton      밟으면 모인 돈을 받는 Part + BillboardGui > TextLabel
├ Conveyor        AssemblyLinearVelocity를 준 Anchored Part
├ Buttons (Folder) 구매 버튼 Part들
├ Items (Folder)   살 수 있는 시설 Model들. 최종 위치에 그대로 배치
└ Drops (Folder)   비워 둠
```
2. 파트는 전부 Anchored. 버튼 Part는 얇은 판 + BillboardGui(`Size 4,0,2,0`, `StudsOffsetWorldSpace 0,2,0`) > TextLabel(`TextScaled`).
3. 버튼 Attribute: `ItemId`(string, Items 안의 모델 이름과 **완전히 같게**), `Price`(number), `Dependency`(string, 먼저 사야 하는 ItemId. 없으면 빈칸).
4. 시설 Attribute:
   - 드로퍼: `DropValue`, `DropInterval`(초) + 드롭이 나올 Part `Spout`.
   - 업그레이더: `Multiplier` + 컨베이어를 가로지르는 Part `Main`(`CanCollide = false`).
   - 벽·계단·장식: 없음.
5. 첫 버튼은 가격 0(Nirv 화면: 첫 드로퍼 무료, 둘째 5, 업그레이더 10). 막히지 않고 바로 수입이 생긴다.
6. 완성한 `Tycoon`을 서버 최대 인원만큼 복제해 옮기고 돌린다. 스크립트는 하나이므로 복제해도 늘지 않는다.
7. 코드(Rojo): `src/server/Tycoon.server.luau`, `src/server/PlayerData.luau`(roblox-data-progression). 맵은 place 파일에 둔다.

시설을 처음부터 제자리에 놓고, 서버가 시작할 때 떼어 냈다가 구매하면 다시 붙인다. 위치 저장도 복제 원본도 필요 없고, 저장 데이터는 ItemId 목록뿐이다.

## 코드 패턴 (Script, `src/server/Tycoon.server.luau`)
```lua
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local PlayerData = require(script.Parent.PlayerData)

local MAX_DROPS, DROP_LIFE = 60, 30
local tycoonOf = {} -- [Player] = state

local function playerOf(hit)
	local character = hit:FindFirstAncestorOfClass("Model")
	return character and Players:GetPlayerFromCharacter(character)
end

local function setup(model)
	-- run: 주인이 바뀔 때마다 증가. 이전 주인의 드로퍼 루프를 끝낸다
	local s = { model = model, owner = nil, run = 0, items = {}, placed = {} }
	for _, item in model.Items:GetChildren() do
		s.items[item.Name] = item
		item.Parent = nil
	end

	local doorLabel = model.Door:FindFirstChildWhichIsA("TextLabel", true)
	local cashLabel = model.CashButton:FindFirstChildWhichIsA("TextLabel", true)

	local function refresh()
		for _, button in model.Buttons:GetChildren() do
			local id, dep = button:GetAttribute("ItemId"), button:GetAttribute("Dependency")
			local show = s.owner ~= nil and s.items[id] ~= nil and not s.placed[id]
				and (dep == nil or dep == "" or s.placed[dep] == true)
			button.Transparency = if show then 0 else 1
			button.CanCollide, button.CanTouch = show, show
			local gui = button:FindFirstChildOfClass("BillboardGui")
			if gui then gui.Enabled = show end
		end
		doorLabel.Text = if s.owner then `{s.owner.DisplayName}의 타이쿤` else "빈 타이쿤"
	end

	local function setStored(data, amount)
		data.tycoonStored = amount
		cashLabel.Text = `${math.floor(amount)}`
	end

	local function runDropper(item, run)
		local interval = math.max(item:GetAttribute("DropInterval"), 0.2)
		while s.run == run do
			if #model.Drops:GetChildren() < MAX_DROPS then
				local drop = Instance.new("Part")
				drop.Size = Vector3.one
				drop.CFrame = item.Spout.CFrame
				drop:SetAttribute("Value", item:GetAttribute("DropValue"))
				drop.Parent = model.Drops
				drop:SetNetworkOwner(nil) -- 클라이언트가 드롭을 옮기거나 Touched를 조작하지 못하게
				Debris:AddItem(drop, DROP_LIFE)
			end
			task.wait(interval)
		end
	end

	local function place(id)
		local item = s.items[id]
		if not item or s.placed[id] then return end
		s.placed[id] = true
		item.Parent = model.Items
		if item:GetAttribute("DropInterval") then task.spawn(runDropper, item, s.run) end
	end

	for id, item in s.items do -- 업그레이더: 드롭 하나에 한 번만 적용
		local mult = item:GetAttribute("Multiplier")
		if mult then
			item.Main.Touched:Connect(function(hit)
				if hit.Parent ~= model.Drops or hit:GetAttribute("Up_" .. id) then return end
				hit:SetAttribute("Up_" .. id, true)
				hit:SetAttribute("Value", hit:GetAttribute("Value") * mult)
			end)
		end
	end

	model.Collector.Touched:Connect(function(hit)
		if hit.Parent ~= model.Drops then return end
		local data = s.owner and PlayerData.get(s.owner)
		local value = hit:GetAttribute("Value")
		hit:Destroy()
		if data then setStored(data, (data.tycoonStored or 0) + value) end
	end)

	model.CashButton.Touched:Connect(function(hit)
		local player = playerOf(hit)
		if not player or player ~= s.owner then return end
		local data = PlayerData.get(player)
		local amount = data and math.floor(data.tycoonStored or 0) or 0
		if amount <= 0 then return end
		setStored(data, data.tycoonStored - amount)
		PlayerData.add(player, "coins", amount)
	end)

	for _, button in model.Buttons:GetChildren() do
		local id, price = button:GetAttribute("ItemId"), button:GetAttribute("Price")
		if not s.items[id] then warn("[Tycoon] Items에 없는 ItemId:", id, button:GetFullName()) end
		local label = button:FindFirstChildWhichIsA("TextLabel", true)
		if label then label.Text = if price > 0 then `{id}  ${price}` else `{id}  무료` end

		button.Touched:Connect(function(hit)
			local player = playerOf(hit)
			if not player or player ~= s.owner or not button.CanTouch or s.placed[id] or not s.items[id] then return end
			local data = PlayerData.get(player)
			if not data or data.coins < price then return end
			PlayerData.set(player, "coins", data.coins - price) -- 결제부터 배치까지 yield 없음
			table.insert(data.tycoon, id)
			place(id)
			refresh()
		end)
	end

	model.Door.Touched:Connect(function(hit) -- 빈 타이쿤 차지, 한 사람당 하나
		local player = playerOf(hit)
		local data = player and PlayerData.get(player)
		if not data or s.owner or tycoonOf[player] then return end
		s.owner, tycoonOf[player] = player, s
		s.run += 1
		data.tycoon = data.tycoon or {}
		for _, id in data.tycoon do place(id) end
		setStored(data, data.tycoonStored or 0)
		refresh()
	end)

	function s.release()
		s.owner = nil
		s.run += 1
		table.clear(s.placed)
		for _, item in s.items do item.Parent = nil end
		model.Drops:ClearAllChildren()
		cashLabel.Text = "$0"
		refresh()
	end

	refresh()
end

for _, model in workspace:WaitForChild("Tycoons"):GetChildren() do setup(model) end

Players.PlayerRemoving:Connect(function(player)
	local s = tycoonOf[player]
	tycoonOf[player] = nil
	if s then s.release() end
end)
```
- 접속하자마자 배정하려면 Door 대신 PlayerAdded에서 PlayerData가 준비된 뒤 빈 타이쿤을 준다.
- 주인 전용 문: 문 파트는 서버에서 막아 두고, 주인 클라이언트만 LocalScript로 `CanCollide = false`. 이동 편의용이며 보안이 아니다. 다른 사람이 들어와도 구매·수금은 서버가 거부한다.
- 환생: `Progression.rebirth`가 성공하면 `data.tycoon = {}`, `data.tycoonStored = 0`으로 비우고 `release()` 후 다시 차지하게 한다(보강).

## 벽 부수기(인크리멘탈)
행동(타격) → 벽 체력 감소 → 깨면 보상·다음 구역 → 도구 강화. 서버에 `HP[player][wall]`를 두고, 타격 요청마다 `간격 ≥ 0.2초`와 거리를 확인한 뒤 `HP -= 도구 공격력`, 0 이하면 **한 번만** 보상하고 해금을 저장한다. 벽의 `CanCollide` 해제는 클라이언트에서 한다(사람마다 진행이 다르다). 첫 벽은 몇 초 안에 깨지게 하고, 첫 타격·첫 돌파·첫 강화를 퍼널로 기록한다(`roblox-growth-analytics`). 강화 판정과 재방문 장치는 `roblox-retention-systems`.

## 가격 밸런스 (보강)
가격보다 **구매 간격(초)** 을 먼저 정한다. 회수 시간 = 가격 ÷ 늘어나는 초당 수입. 아래를 커맨드 바에서 돌려 구간마다 기다리는 시간을 본다.
```lua
local steps = { -- 이름, 가격, 초당 수입 증가(+) 또는 배수(x)
	{ "Dropper1", 0, add = 1 }, { "Dropper2", 5, add = 1 }, { "Upgrader", 10, mul = 2 },
	{ "Dropper3", 60, add = 3 }, { "Floor2", 200, add = 0 },
}
local add, mul, total = 0, 1, 0
for _, s in steps do
	local income = add * mul
	local wait = if s[2] == 0 then 0 else s[2] / income
	total += wait
	add += s.add or 0
	mul *= s.mul or 1
	print(string.format("%-10s 가격 %-6d 대기 %5.0f초  누적 %5.1f분  수입 %g/초", s[1], s[2], wait, total / 60, add * mul))
end
```
- 시작 기준(보강, 플레이 테스트로 조정): 처음 5개는 5~20초, 1층 끝까지 5~10분, 이후 간격은 서서히 늘린다. 대기가 갑자기 3배 뛰는 구간이 이탈 지점 후보다.
- 수입이 없는 장식만 연달아 두지 않는다. 배수 시설은 겹치면 폭증하므로 개수를 제한한다.
- 돈을 낸 사람만 진행되는 벽을 만들지 않는다. 유료 부스트는 효과와 시간을 표시한다.

## 함정·자주 나는 오류
- `ItemId`/`Dependency` 철자가 모델 이름과 다르면 버튼이 안 나오거나 구매되지 않는다. 시작할 때 뜨는 경고를 본다.
- 드롭 물리 비용: 인원 × 드로퍼 수만큼 파트가 생긴다. `MAX_DROPS`와 수명을 두고, 그래도 느리면 수입은 서버에서 초당 계산하고 드롭은 클라이언트 연출로만 만든다.
- 상한에 걸리면 수입이 줄어든다. 컨베이어가 빠져나가는 시간 × 초당 드롭 수 < `MAX_DROPS`인지 확인.
- `Touched`는 여러 번 온다. 위 코드는 구매 여부, 드롭 삭제, 업그레이드 표시로 중복을 막는다.
- 캐릭터의 Touched는 클라이언트가 조작할 수 있다. 멀리서 버튼을 밟은 척해도 돈은 정상 차감되므로 피해가 작다. 보상만 주는 파트라면 거리와 시간을 추가로 검사한다.
- `PlayerData.DEFAULT`에 표를 새로 넣으면 얕은 복사 때문에 플레이어끼리 공유된다. 여기처럼 `data.x = data.x or {}`로 만든다.
- Toolbox 컨베이어·타이쿤 키트는 안의 스크립트를 지우고 모양만 쓴다.

## 영상 방식과 현재 방식 차이
| 영상 | 이 스킬 |
|---|---|
| 드로퍼·수집기·버튼마다 Script(Nirv) | 서버 Script 하나 + Attribute |
| StringValue/IntValue `Item`, `Price`, `Dependency` | Attribute |
| 숫자 `Id`로 시설 구분(AlvinBlox) | 모델 이름. 출시 후 이름 변경 금지 |
| ReplicatedStorage/ServerStorage에 복제본을 두고 구매 때 복제 | 원본을 떼었다 붙임 |
| 템플릿 1개를 접속할 때 복제, `SetPrimaryPartCFrame`(B Ricey) | 미리 놓은 타이쿤. 복제가 필요하면 `PivotTo` |
| 클래스 `new/Init/Destroy` + 컴포넌트(B Ricey) | 시설 종류가 드로퍼·업그레이더 이상으로 늘면 도입 |
| ProfileService | 유지보수 종료. 새 프로젝트는 ProfileStore 또는 PlayerData |

## 검증 (Studio Play, 코드는 Studio 실행 전)
1. 문을 밟아 차지 → 무료 드로퍼 → 드롭이 수집기에 닿으면 표시 금액 증가 → 버튼으로 수금.
2. 돈이 부족하면 구매되지 않고, 구매하면 정확히 한 번 차감되고 다음 버튼이 나타난다.
3. 업그레이더를 지난 드롭만 배수 적용, 두 번 닿아도 한 번.
4. 서버 + 클라이언트 2명: 남의 버튼·수금 불가, 두 타이쿤 동시 차지 불가.
5. 나갔다 다시 차지: 시설 복원, 드로퍼가 두 배 속도로 돌지 않음.
6. 5분 방치 후 `Drops` 개수가 상한 이하인지.

## 출처 (✔ = 화면 확인)
- ✔ AlvinBlox, How to Make a Tycoon: https://youtu.be/XY6Ig48tAnk
- ✔ Nirv, Tycoon in 20 Minutes(음성 없음, 화면 자막으로 확인): https://youtu.be/ZhlvcOTtKE4
- B Ricey, Tycoon #1 Basic Setup: https://youtu.be/Gart69xNY-M
- MonzterDEV, Simulator Episode 1: https://youtu.be/-_oWNoGLZl8
- ✔ HowToRoblox, How to make a SIMULATOR: https://youtu.be/EXslaonzfz0
- 공식·원본(2026-12-22 확인): https://create.roblox.com/docs/physics/network-ownership , https://github.com/MadStudioRoblox/ProfileService
