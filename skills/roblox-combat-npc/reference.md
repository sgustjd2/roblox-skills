# roblox-combat-npc 코드 모음

[SKILL.md](SKILL.md)의 보조 문서. Studio 실행 검증 전 코드.

## 1. 공용 피해 모듈 (팀킬·자해 방지, 처치자 기록)
`ServerScriptService/Server/Combat` (ModuleScript, Rojo `src/server/Combat.luau`)

```lua
local Players = game:GetService("Players")
local Combat = {}

-- 실제로 피해를 줬으면 true
function Combat.damage(attacker: Player, targetModel: Model, amount: number): boolean
	local hum = targetModel:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or targetModel == attacker.Character then return false end
	local victim = Players:GetPlayerFromCharacter(targetModel)
	if victim and not attacker.Neutral and not victim.Neutral and victim.Team == attacker.Team then
		return false
	end
	hum:SetAttribute("LastAttacker", attacker.UserId)
	hum:TakeDamage(amount)
	return true
end

-- 영역 안의 Humanoid 모델을 중복 없이
function Combat.modelsIn(parts: { BasePart }): { Model }
	local seen, list = {}, {}
	for _, part in parts do
		local model = part:FindFirstAncestorOfClass("Model")
		if model and not seen[model] and model:FindFirstChildOfClass("Humanoid") then
			seen[model] = true
			table.insert(list, model)
		end
	end
	return list
end

return Combat
```

## 2. 근접 무기
Tool 안 `Script` (서버). `Tool.Activated`는 서버에서도 받는다.

```lua
local Players = game:GetService("Players")
local Combat = require(game:GetService("ServerScriptService").Server.Combat)

local tool = script.Parent
local DAMAGE, COOLDOWN = 50, 0.7 -- 애니메이션 길이와 맞춘다
local ready = true

tool.Activated:Connect(function()
	local player = Players:GetPlayerFromCharacter(tool.Parent)
	local root = player and tool.Parent:FindFirstChild("HumanoidRootPart")
	if not root or not ready then return end
	ready = false
	local parts = workspace:GetPartBoundsInBox(root.CFrame * CFrame.new(0, 0, -4), Vector3.new(6, 5, 6))
	for _, model in Combat.modelsIn(parts) do
		Combat.damage(player, model, DAMAGE)
	end
	task.wait(COOLDOWN)
	ready = true
end)
```

Tool 안 `LocalScript` (애니메이션)

```lua
local tool = script.Parent
local track, busy

tool.Equipped:Connect(function()
	local animator = tool.Parent:WaitForChild("Humanoid"):WaitForChild("Animator")
	track = animator:LoadAnimation(tool:WaitForChild("Animation"))
	track.Priority = Enum.AnimationPriority.Action
end)

tool.Unequipped:Connect(function()
	if track then track:Stop() end
end)

tool.Activated:Connect(function()
	if busy or not track then return end
	busy = true
	track:Play()
	task.wait(0.7)
	busy = false
end)
```

## 3. 지점 지정 스킬 (메테오형)
Tool 안에 RemoteEvent `SkillEvent`. LocalScript:

```lua
local tool = script.Parent
local mouse = game:GetService("Players").LocalPlayer:GetMouse()
tool.Activated:Connect(function()
	tool.SkillEvent:FireServer(mouse.Hit.Position) -- 위치만 보낸다
end)
```

Script (서버). `ReplicatedStorage/Skill/Meteor`는 Anchored=true, CanCollide=false 파트.

```lua
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Combat = require(game:GetService("ServerScriptService").Server.Combat)

local tool = script.Parent
local COOLTIME, DAMAGE, RADIUS, HEIGHT, MAX_RANGE = 5, 20, 10, 100, 150
local nextUse = 0

tool.SkillEvent.OnServerEvent:Connect(function(player, pos)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if tool.Parent ~= char or not root then return end -- 장착한 본인만
	if typeof(pos) ~= "Vector3" or not ((pos - root.Position).Magnitude <= MAX_RANGE) then return end -- NaN도 걸러짐
	if os.clock() < nextUse then return end
	nextUse = os.clock() + COOLTIME

	local part = game.ReplicatedStorage.Skill.Meteor:Clone()
	part.Position = pos + Vector3.yAxis * HEIGHT
	part.Parent = workspace
	local tween = TweenService:Create(part, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = pos })
	tween.Completed:Once(function()
		for _, model in Combat.modelsIn(workspace:GetPartBoundsInRadius(pos, RADIUS)) do
			Combat.damage(player, model, DAMAGE)
		end
		Debris:AddItem(part, 0.5)
	end)
	tween:Play()
end)
```

변형: 번개·손 = 트윈 없이 pos에 생성 후 즉시 판정, 레이저 = `GetPartBoundsInBox`로 긴 상자 판정, 파이어볼 = 0.2초 간격 5발.

## 4. 확률 드랍
`ServerScriptService/Server/Drops` (ModuleScript, `src/server/Drops.luau`). 몬스터가 죽을 때 `Drops.onDeath(mob, level)` 호출(MobController에서 `hum.Died:Once`).

```lua
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local TABLES = {
	[1] = { { name = "Handgun", weight = 10 }, { name = "DiamondSword", weight = 20 }, { name = "IronSword", weight = 70 } },
}

local function roll(entries)
	local total = 0
	for _, e in entries do total += e.weight end
	local x = Random.new():NextNumber() * total
	for _, e in entries do
		x -= e.weight
		if x < 0 then return e.name end
	end
	return entries[#entries].name
end

local Drops = {}

function Drops.onDeath(mob: Model, level: number)
	local hum = mob:FindFirstChildOfClass("Humanoid")
	local player = Players:GetPlayerByUserId(hum:GetAttribute("LastAttacker") or 0)
	if not player then return end
	local name = roll(TABLES[level])
	local item = ServerStorage.Drops["Level" .. level]:FindFirstChild(name)
	if item and not player.Backpack:FindFirstChild(name) then
		item:Clone().Parent = player.Backpack
	end
end

return Drops
```

`Backpack` 지급은 리스폰하면 사라진다. 영구 보유는 인벤토리 저장(pcall DataStore)이 필요하다.

## 5. 펫 추종
서버에서 착용 처리(소유 확인 후). `petTemplate`은 Part(또는 PrimaryPart가 있고 내부가 용접된 Model의 PrimaryPart) 기준.

```lua
local function equipPet(player: Player, petTemplate: BasePart)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local pet = petTemplate:Clone()
	pet.Anchored, pet.CanCollide, pet.Massless = false, false, true
	pet.CFrame = root.CFrame * CFrame.new(3, 1, 4)

	local goal = Instance.new("Attachment")
	goal.CFrame = CFrame.new(3, 1, 4) -- 펫마다 다르게 주면 겹치지 않는다
	goal.Parent = root
	local own = Instance.new("Attachment", pet)

	for _, class in { "AlignPosition", "AlignOrientation" } do
		local align = Instance.new(class)
		align.Attachment0, align.Attachment1 = own, goal
		align.Responsiveness = 25
		align.Parent = pet
	end
	pet.AlignPosition.MaxForce = 1e5
	pet.Destroying:Once(function() goal:Destroy() end)
	pet.Parent = player.Character -- 사망 시 함께 정리
	pet:SetNetworkOwner(player) -- 끊김 방지. 펫 위치를 판정에 쓰지 않는다
end
```

뽑기: `ProximityPrompt.Triggered`(서버) > 코인 확인·차감 > 가중치 추첨(4번의 `roll`) > 인벤토리에 추가. 코인 배수는 서버가 착용 펫 목록에서 계산한다.

## 6. 머리 위 이름·체력바
`ReplicatedStorage/NameTag` = BillboardGui(`Size={0,200},{0,60}`, `StudsOffset=0,2.5,0`, `MaxDistance=60`) 안에 TextLabel `name`, Frame `Back` > Frame `Fill`(초록, `Size={1,0},{1,0}`).
`ServerScriptService` Script:

```lua
local Players = game:GetService("Players")
local template = game:GetService("ReplicatedStorage"):WaitForChild("NameTag")

local function onCharacter(player: Player, char: Model)
	local hum = char:WaitForChild("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- 기본 이름표 숨김
	local tag = template:Clone()
	tag.name.Text = player.DisplayName
	local function update()
		tag.Back.Fill.Size = UDim2.fromScale(math.clamp(hum.Health / hum.MaxHealth, 0, 1), 1)
	end
	hum.HealthChanged:Connect(update)
	hum:GetPropertyChangedSignal("MaxHealth"):Connect(update)
	update()
	tag.Parent = char:WaitForChild("Head")
end

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(char) onCharacter(player, char) end)
end)
```

- 제작자/부제작자 칭호는 이름 문자열 대신 `player.UserId` 비교. 팀 이름·색은 `player.Team.Name`, `player.TeamColor.Color`.
- 몬스터 체력바도 같은 Billboard를 템플릿에 넣고 같은 `update`를 쓴다.
- 화면 고정 체력바는 ScreenGui의 LocalScript에서 같은 방식(`HealthChanged`), `ResetOnSpawn=true`. 기본 체력바를 숨기려면 `StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)`.

## 7. 킬로그
서버: `ReplicatedStorage/KilledPlayer` RemoteEvent. 서버→클라이언트 전용이므로 `OnServerEvent`는 연결하지 않는다.

```lua
local Players = game:GetService("Players")
local remote = game:GetService("ReplicatedStorage"):WaitForChild("KilledPlayer")

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(char)
		local hum = char:WaitForChild("Humanoid")
		hum.Died:Once(function()
			local killer = Players:GetPlayerByUserId(hum:GetAttribute("LastAttacker") or 0)
			if killer then
				remote:FireAllClients(killer.DisplayName, player.DisplayName)
			end
		end)
	end)
end)
```

LocalScript (`StarterPlayerScripts`):

```lua
local TextChatService = game:GetService("TextChatService")
game.ReplicatedStorage:WaitForChild("KilledPlayer").OnClientEvent:Connect(function(killer, victim)
	local channel = TextChatService:WaitForChild("TextChannels"):WaitForChild("RBXSystem")
	channel:DisplaySystemMessage(`<font color="#82FF23">{killer} 이(가) {victim} 을(를) 처치했습니다.</font>`)
end)
```
