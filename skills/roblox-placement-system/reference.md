# 배치 시스템 참고

## 1. 클라이언트 (LocalScript, `src/client/Placement.client.luau`)
GUI 버튼은 `start(id)`, `rotate()`, `confirm()`, `stop()`을 부르면 된다. 가구 버튼은 `Furniture:GetChildren()`을 `Order`로 정렬해 템플릿 버튼을 복제한다(`roblox-gui-ui`).
```lua
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Grid = require(RS:WaitForChild("Shared"):WaitForChild("PlacementGrid"))

local player = Players.LocalPlayer
local furniture = RS:WaitForChild("Furniture")
local placeRemote = RS:WaitForChild("PlaceItem")
local removeRemote = RS:WaitForChild("RemoveItem")

local ghost, highlight, template, step
local rot, cellX, cellZ = 0, 0, 0
local touchPos: Vector2? = nil
local busy = false

local function myPlot(): BasePart?
	for _, plot in workspace.Plots:GetChildren() do
		if plot:GetAttribute("OwnerUserId") == player.UserId then return plot end
	end
	return nil
end

local function pointerRay(): Ray
	local camera = workspace.CurrentCamera
	if touchPos then return camera:ScreenPointToRay(touchPos.X, touchPos.Y) end
	local m = UIS:GetMouseLocation()
	return camera:ViewportPointToRay(m.X, m.Y)
end

-- 포인터가 가리키는 플롯 윗면의 점. 레이캐스트가 아니라 평면 계산이라 가구·고스트에 막히지 않는다
local function pointOnPlot(plot: BasePart): Vector3?
	local ray = pointerRay()
	local o = plot.CFrame:PointToObjectSpace(ray.Origin)
	local d = plot.CFrame:VectorToObjectSpace(ray.Direction)
	if d.Y > -0.01 then return nil end
	local t = (plot.Size.Y / 2 - o.Y) / d.Y
	if t < 0 or t > 300 then return nil end
	return plot.CFrame:PointToWorldSpace(o + d * t)
end

local function stop()
	if step then step:Disconnect() end
	if ghost then ghost:Destroy() end
	step, ghost, highlight, template, touchPos = nil, nil, nil, nil, nil
end

local function update()
	local plot = myPlot()
	if not plot then return end
	local point = pointOnPlot(plot)
	if point then cellX, cellZ = Grid.fromWorld(plot, template, rot, point) end
	ghost:PivotTo(Grid.toCFrame(plot, template, cellX, cellZ, rot))
	local ok = Grid.canPlace(plot, template, cellX, cellZ, rot)
	highlight.FillColor = if ok then Color3.fromRGB(80, 220, 120) else Color3.fromRGB(230, 70, 70)
end

local function start(id: string)
	stop()
	template = furniture:FindFirstChild(id)
	if not template then return end
	ghost = template:Clone()
	for _, part in ghost:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
			part.Transparency = math.max(part.Transparency, 0.5)
		end
	end
	highlight = Instance.new("Highlight")
	highlight.FillTransparency = 0.6
	highlight.Parent = ghost
	ghost.Parent = workspace
	step = RunService.PreRender:Connect(update)
end

local function rotate() rot = (rot + 1) % 4 end

local function confirm()
	if not template or busy then return end
	busy = true
	local called, ok, reason = pcall(function() return placeRemote:InvokeServer(template.Name, cellX, cellZ, rot) end)
	busy = false
	if not called or not ok then warn(reason or ok) end -- 화면 알림으로 교체
end

local function removeUnderPointer()
	local ray = pointerRay()
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 300)
	local plot = myPlot()
	local item = hit and hit.Instance
	while item and plot and item.Parent ~= plot.PlacedItems do item = item.Parent end
	if item then removeRemote:InvokeServer(item) end
end

UIS.InputBegan:Connect(function(input, processed)
	if processed then return end -- GUI 클릭, 채팅 입력 제외
	if input.KeyCode == Enum.KeyCode.R then rotate()
	elseif input.KeyCode == Enum.KeyCode.Q then stop()
	elseif input.KeyCode == Enum.KeyCode.X then removeUnderPointer()
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 then confirm() end
end)

-- 모바일: 탭은 위치만 옮기고, 설치는 화면의 확인 버튼(confirm)으로
UIS.TouchTapInWorld:Connect(function(position, processed)
	if template and not processed then touchPos = position end
end)
```
- `X` 철거는 되돌릴 수 없으므로 실제 게임에서는 모드 전환 + 대상 강조 후 클릭으로 바꾼다.
- 터치 좌표의 GUI 여백 보정은 공식 문서로 확인하지 못했다. 실제 기기에서 탭 위치와 고스트가 세로로 어긋나면 `ViewportPointToRay`로 바꿔 비교한다.
- StreamingEnabled 게임은 멀리 있는 플롯이 클라이언트에 없을 수 있다. 플롯을 Model로 감싸 `ModelStreamingMode = Persistent`로 하거나 배치 버튼을 플롯 근처에서만 켠다.

## 2. 블록 쌓기형 (3D 칸)
맞은 지점에서 면의 Normal 방향으로 반 칸 나가면 새 블록이 들어갈 칸의 안쪽이다. 바닥, 벽, 천장에 모두 맞는다.
```lua
-- 클라이언트: 레이 결과를 칸 번호로 (hit = workspace:Raycast 결과, 고스트와 캐릭터 제외)
local function blockCell(plot: BasePart, hit: RaycastResult): Vector3
	local p = plot.CFrame:PointToObjectSpace(hit.Position + hit.Normal * CELL / 2)
	local corner = Vector3.new(plot.Size.X / 2, -plot.Size.Y / 2, plot.Size.Z / 2)
	return ((p + corner) / CELL):Floor()
end

-- 서버: 칸 -> 월드. 회전은 위와 같이 0~3만 받는다
local function blockCFrame(plot: BasePart, c: Vector3): CFrame
	local corner = Vector3.new(plot.Size.X / 2, -plot.Size.Y / 2, plot.Size.Z / 2)
	return plot.CFrame * CFrame.new((c + Vector3.one / 2) * CELL - corner)
end
```
서버 검사 순서: 정수인지(좌표마다) → 0 이상, 가로세로·높이 상한 미만 → `occupied["x,y,z"]`가 비었는지 → 바닥(y = 0)이거나 여섯 이웃 칸 중 하나가 차 있는지 → 캐릭터가 있고 거리 25 studs 이내인지(B Ricey 영상 값) → 재료 차감.
`occupied`는 플롯별 Lua 표로 두고 저장도 `{ id, x, y, z, r }` 배열로 한다.

## 3. 자가 점검 (Studio 커맨드 바, 편집 모드)
```lua
local Grid = require(game.ReplicatedStorage.Shared.PlacementGrid)
local plot = Instance.new("Part")
plot.Size, plot.CFrame = Vector3.new(48, 1, 48), CFrame.new(100, 5, -30) * CFrame.Angles(0, math.pi / 2, 0)
local placed = Instance.new("Folder"); placed.Name = "PlacedItems"; placed.Parent = plot
local sofa = Instance.new("Model")
local box = Instance.new("Part"); box.Size = Vector3.new(8, 4, 4); box.Parent = sofa; sofa.PrimaryPart = box
for rot = 0, 3 do -- 칸 -> 월드 -> 칸이 제자리로 돌아오는지
	local cf = Grid.toCFrame(plot, sofa, 3, 7, rot)
	local x, z = Grid.fromWorld(plot, sofa, rot, cf.Position)
	assert(x == 3 and z == 7, `왕복 실패 rot={rot}: {x},{z}`)
end
assert(Grid.canPlace(plot, sofa, 10, 11, 0) and not Grid.canPlace(plot, sofa, 11, 11, 0)) -- 경계
assert(Grid.canPlace(plot, sofa, 11, 10, 1)) -- 회전하면 1x2
local item = sofa:Clone(); item:SetAttribute("X", 0); item:SetAttribute("Z", 0); item:SetAttribute("Rot", 0); item.Parent = placed
assert(not Grid.canPlace(plot, sofa, 1, 0, 0) and Grid.canPlace(plot, sofa, 2, 0, 0)) -- 겹침, 맞닿음
assert(not Grid.validRequest(0.5, 0, 0) and not Grid.validRequest(0 / 0, 0, 0) and not Grid.validRequest(0, 0, 4))
print("PlacementGrid OK")
```
모듈을 고친 뒤에는 커맨드 바의 `require`가 이전 결과를 캐시할 수 있으니 `require(모듈:Clone())`으로 다시 확인한다.
