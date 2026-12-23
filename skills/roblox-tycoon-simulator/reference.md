# 시뮬레이터 (수집 → 판매 → 업그레이드 → 구역)

## 1. 루프와 데이터
클릭/누르고 있기 → 도구만큼 획득(가방 용량까지) → 판매 구역에서 코인으로 → 더 좋은 도구·가방 구매 → 다음 구역 해금.
- 지갑 재화(coins)와 가방 재화(held)를 나눈다. 가방 용량이 판매하러 가는 이유를 만든다.
- HowToRoblox 영상 시작 값: 1회 4개, 간격 0.5초, 개당 2코인.
- 상점 규칙: 구매하면 자동 장착, 이미 있으면 장착만. 잠긴 구역의 물건은 실루엣과 필요한 구역 이름을 표시. 정렬은 구역 순서 → 가격.
- 저장: `data.sim` 하나에 `held, owned, equipped, zones`. 구성은 아래 코드가 만든다.

## 2. 설정 (ModuleScript, `src/shared/SimConfig.luau`)
```lua
return {
	RATE = 0.5, -- 수집 간격(초)
	SELL_PRICE = 2,
	tools = {
		Starter = { order = 1, price = 0, power = 4 },
		Common = { order = 2, price = 250, power = 10 },
		Rare = { order = 3, price = 2500, power = 30, zone = "Forest" },
	},
	bags = {
		Starter = { order = 1, price = 0, capacity = 40 },
		Common = { order = 2, price = 200, capacity = 120 },
		Rare = { order = 3, price = 2000, capacity = 500, zone = "Forest" },
	},
	zones = { Forest = { order = 1, price = 5000 } },
}
```

## 3. 서버 (Script, `src/server/Simulator.server.luau`)
`Workspace.SellZones` 폴더에 판매 구역 Part(Anchored, `CanCollide = false`, 높이는 캐릭터보다 크게).
```lua
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS:WaitForChild("Shared").SimConfig)
local PlayerData = require(script.Parent.PlayerData)

local function make(class, name)
	local r = Instance.new(class)
	r.Name, r.Parent = name, RS
	return r
end
local collect = make("RemoteEvent", "SimCollect") -- 인자 없음: "수집했다"만
local buy = make("RemoteFunction", "SimBuy")
local stateEvent = make("RemoteEvent", "SimState")

local SLACK = 0.2 -- 네트워크 흔들림 허용. 평균 속도는 RATE를 넘지 못한다
local nextAt = {}

local function simOf(player)
	local data = PlayerData.get(player)
	return data and data.sim, data
end

local function sync(player)
	local sim = simOf(player)
	if sim then stateEvent:FireClient(player, sim) end
end

collect.OnServerEvent:Connect(function(player)
	local sim = simOf(player)
	if not sim then return end
	local now = os.clock()
	local due = nextAt[player] or 0
	if due - now > SLACK then return end
	nextAt[player] = math.max(due, now) + Config.RATE

	local gain = math.min(Config.tools[sim.equipped.tools].power, Config.bags[sim.equipped.bags].capacity - sim.held)
	if gain <= 0 then return end -- 가득 참, 또는 작은 가방으로 바꿈
	sim.held += gain
	sync(player)
end)

-- kind: "tools" | "bags" | "zones"
buy.OnServerInvoke = function(player, kind, name)
	local sim, data = simOf(player)
	if not sim or (kind ~= "tools" and kind ~= "bags" and kind ~= "zones") or type(name) ~= "string" then return false end
	local info = Config[kind][name]
	if not info then return false end

	local owned = if kind == "zones" then sim.zones else sim.owned[kind]
	if not owned[name] then
		if info.zone and not sim.zones[info.zone] then return false, "구역이 잠겨 있습니다" end
		if data.coins < info.price then return false, "코인이 부족합니다" end
		PlayerData.set(player, "coins", data.coins - info.price)
		owned[name] = true
	end
	if kind ~= "zones" then sim.equipped[kind] = name end
	sync(player)
	return true
end

local function inZone(position)
	for _, zone in workspace.SellZones:GetChildren() do
		local p, half = zone.CFrame:PointToObjectSpace(position), zone.Size / 2
		if math.abs(p.X) <= half.X and math.abs(p.Y) <= half.Y and math.abs(p.Z) <= half.Z then return true end
	end
	return false
end

task.spawn(function() -- 구역 안에 서 있으면 1초마다 판매
	while true do
		task.wait(1)
		for _, player in Players:GetPlayers() do
			local sim = simOf(player)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if sim and root and sim.held > 0 and inZone(root.Position) then
				local amount = sim.held * Config.SELL_PRICE
				sim.held = 0
				PlayerData.add(player, "coins", amount)
				sync(player)
			end
		end
	end
end)

local function onAdded(player)
	while player.Parent and not PlayerData.get(player) do task.wait(0.2) end
	local data = PlayerData.get(player)
	if not player.Parent or not data then return end
	data.sim = data.sim or {
		held = 0, zones = {},
		owned = { tools = { Starter = true }, bags = { Starter = true } },
		equipped = { tools = "Starter", bags = "Starter" },
	}
	sync(player)
end
Players.PlayerAdded:Connect(onAdded)
for _, p in Players:GetPlayers() do task.spawn(onAdded, p) end
Players.PlayerRemoving:Connect(function(player) nextAt[player] = nil end)
```
- 설정에서 물건을 지우면 장착 중인 플레이어가 오류를 낸다. 지우지 말고 상점에서 숨기거나, `onAdded`에서 없는 이름을 `Starter`로 바꾼다.
- 구역 벽: 해금한 사람의 클라이언트에서만 `CanCollide = false`. 구역 안의 보상은 서버가 `sim.zones`로 다시 확인한다.

## 4. 클라이언트 (LocalScript, `src/client/Simulator.client.luau`)
```lua
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Config = require(RS:WaitForChild("Shared"):WaitForChild("SimConfig"))
local collect, stateEvent = RS:WaitForChild("SimCollect"), RS:WaitForChild("SimState")

local sim
local holding, cooldown = false, 0

stateEvent.OnClientEvent:Connect(function(new)
	sim = new
	-- HUD: `{sim.held} / {Config.bags[sim.equipped.bags].capacity}`, 상점 버튼 상태 갱신
end)

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end
UIS.InputBegan:Connect(function(input, processed)
	if isPress(input) and not processed then holding = true end
end)
UIS.InputEnded:Connect(function(input)
	if isPress(input) then holding = false end
end)

RunService.Heartbeat:Connect(function(dt)
	cooldown -= dt
	if not sim or not holding or cooldown > 0 then return end
	if sim.held >= Config.bags[sim.equipped.bags].capacity then return end -- "가방이 가득 찼습니다" 안내
	cooldown = Config.RATE
	collect:FireServer()
	-- 획득 팝업, 소리는 여기서 바로 재생(결과를 기다리지 않아 반응이 빠르다)
end)
```
모바일에서 이동 조이스틱을 누르는 것도 Touch 입력이다. 조이스틱 영역이 `processed`로 걸러지는지 기기에서 확인하고, 아니면 수집 버튼을 따로 둔다.

숫자 표시(공유 모듈에 추가):
```lua
local function short(n: number): string -- 1234567 -> 1.23M
	local units = { "", "K", "M", "B", "T", "Qa" }
	local i = 1
	while n >= 1000 and i < #units do n /= 1000; i += 1 end
	return if i == 1 then tostring(math.floor(n)) else string.format("%.2f%s", math.floor(n * 100) / 100, units[i])
end
```
코인이 2^53(약 9천조)을 넘으면 정수가 정확하지 않다. 그 전에 환생이나 새 재화로 끊는다.

HUD는 Scale 크기 + UICorner + 세로 UIListLayout. 재화 칸 하나를 만들어 복제하고 큰 숫자(예: 30,000,000)를 넣어 넘치지 않는지 본다(MonzterDEV).

## 5. 커지는 연출 (버블 등)
모인 양을 크기로 보여주면 진행이 눈에 보인다. `Model:ScaleTo(1 + math.log(1 + held))`처럼 로그로 키워야 화면을 덮지 않는다. NumberValue를 Tween하고 `Changed`에서 `ScaleTo`. 캐릭터에 용접된 모델은 크기를 바꾸는 동안 용접을 잠시 풀지 않으면 캐릭터가 튕길 수 있다. 파트는 `Massless = true`, 충돌·터치·쿼리 모두 끈다.

## 6. 영상 방식과 차이
| 영상 | 여기 |
|---|---|
| 서버 쿨타임을 0.2초 줄여 여유를 줌(실제 0.3초 간격까지 허용) | 순간 흔들림만 허용하고 평균은 0.5초 유지 |
| Touched/TouchEnded로 닿은 신체 부위 목록 관리 | 1초마다 위치 검사 |
| 스탯을 Value 객체로 만들고 변경을 프로필에 되써넣음 | 저장 표가 원본, 클라이언트에는 사본 전송 |
| 데이터 로드 전 스폰을 막으려고 `CharacterAutoLoads`를 끄고 직접 스폰 | 데이터가 올 때까지 UI가 기다림 |
| 파트를 못 찾아서 StreamingEnabled를 끔 | 켜 두고 `WaitForChild`나 Persistent 모델 사용 |
| `repeat wait(1) until player.leaderstats` | `WaitForChild("leaderstats")` |

## 7. 밸런스 (보강)
- 초당 코인 = `power / RATE * SELL_PRICE`, 가방이 차는 시간 = `capacity / power * RATE`.
- 예시 설정에서 Starter는 초당 16코인, 가방은 5초면 찬다. 판매 구역까지 왕복 10초면 실제 수입은 1/3이다. 왕복 시간을 넣어 계산한다.
- 가방이 차는 시간은 왕복 시간의 2~4배에서 시작해 조정한다.

## 8. 검증
1. 누르고 있으면 0.5초마다 증가, 용량에서 멈춤. 판매 구역에 서 있으면 0이 되고 코인 증가.
2. 커맨드 바(클라이언트)에서 `SimCollect:FireServer()`를 100번 연속 호출: 한두 번만 반영.
3. `SimBuy`에 없는 이름, 잠긴 구역 물건, 숫자·표 전달: 거부, 코인 변화 없음.
4. 구매 → 자동 장착 → 재접속 후 유지. 2인 테스트에서 값이 섞이지 않음.
