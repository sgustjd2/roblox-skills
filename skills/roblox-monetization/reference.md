# 상점·패스 활용·의류·광고 상세

## 게임 재화 상점 (Robux 아님)
영상 구성: 발판(빌보드 "Shop") 터치 → `RemoteEvent:FireClient` → ScreenGui 열기, 닫기 X, ScrollingFrame에 상품 카드(이미지, ItemName, 설명, 가격, 구매 버튼), 남은 재화 표시. 상품 추가는 카드 복제.
영상 문제: 가격을 버튼의 LocalScript에 두고 서버로 보낸다. **클라이언트는 상품 ID만 보내고 가격은 서버 표에서** 읽는다.

Server Script (`src/server`)
```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local PlayerData = require(script.Parent.PlayerData)

local ITEMS = { -- 상품 원본은 ServerStorage/ShopItems
	ClassicSword = { price = 100 },
	Pistol = { price = 500 },
}

local buy = Instance.new("RemoteFunction")
buy.Name, buy.Parent = "BuyItem", ReplicatedStorage

buy.OnServerInvoke = function(player, name)
	local item = type(name) == "string" and ITEMS[name]
	local data = PlayerData.get(player)
	if not item or not data then return false, "구매할 수 없음" end
	local backpack = player:FindFirstChild("Backpack")
	local gear = player:FindFirstChild("StarterGear")
	if not backpack or not gear then return false, "잠시 후 다시" end
	if gear:FindFirstChild(name) then return false, "이미 보유" end
	if data.coins < item.price then return false, "코인 부족" end

	local template = ServerStorage.ShopItems[name]
	PlayerData.add(player, "coins", -item.price) -- 검사~차감 사이에 yield 없음
	template:Clone().Parent = backpack
	template:Clone().Parent = gear
	return true
end
```
영상 상점은 구매 아이템이 재접속하면 사라진다. 영구 판매라면 PlayerData에 `owned[name] = true`를 저장하고 접속 때 지급 (보강).

터치로 열기 (파트 안 Server Script)
```lua
local open = game:GetService("ReplicatedStorage"):WaitForChild("OpenShop") -- RemoteEvent
script.Parent.Touched:Connect(function(hit)
	if hit.Name ~= "HumanoidRootPart" then return end
	local player = game:GetService("Players"):GetPlayerFromCharacter(hit.Parent)
	if player then open:FireClient(player) end
end)
```
LocalScript: `open.OnClientEvent:Connect(function() frame.Visible = true end)`, X 버튼은 `frame.Visible = false`. ProximityPrompt를 쓰면 RemoteEvent 없이 LocalScript에서 `prompt.Triggered`로 열 수 있다 (보강).

## 키로 상점·인벤토리 열기 (LocalScript)
```lua
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local frame = script.Parent
local shown, hidden = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.5, 1.5) -- AnchorPoint 0.5,0.5
local info = TweenInfo.new(0.3, Enum.EasingStyle.Back)
local open = false

local function toggle()
	open = not open
	frame.Visible = true
	local tween = TweenService:Create(frame, info, { Position = if open then shown else hidden })
	tween.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed and not open then frame.Visible = false end
	end)
	tween:Play()
end

UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.F then toggle() end
end)
```
`processed` 확인이 없으면 채팅 입력 중에도 열린다(영상 코드). WASD·Space 키는 피하고, 모바일용 화면 버튼도 둔다. 영상의 1.5초 애니메이션은 느리다고 영상에서도 언급.

## 패스 활용
- **2배 코인**: 서버 지급 지점에서 `amount * (player:GetAttribute("DoubleCoins") and 2 or 1)`. 클라이언트 효과 문구 "+1"도 속성을 읽어 맞춘다.
- **패스 팀**: 소유하면 `player.Team = Teams.VIP`, 아니면 기본 팀. VIP 팀은 `AutoAssignable = false`. 영상처럼 `TeamColor = BrickColor.new("New Yeller")`도 동작.
- **VIP 태그**: ReplicatedStorage(서버만 쓰면 ServerStorage)의 BillboardGui를 `player.CharacterAdded`마다 Head에 복제, `StudsOffset`/`ExtentsOffset` Y≈3. 기본 이름을 숨기려면 `Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None`(영상은 문자열 "None"). 영상은 StarterCharacterScripts에 Script를 둔다.
- **트레일 패스 상점**: Attachment 2개 + `Trail`(Attachment0/1, Color, Lifetime≈0.7)을 만들어 ServerStorage에 보관. 버튼은 미보유면 가격+구매창, 보유면 "장착/해제". 장착은 RemoteEvent로 **트레일 이름만** 보내고 서버가 패스 소유를 확인한 뒤 HumanoidRootPart에 Attachment와 Trail을 붙인다.
```lua
equip.OnServerEvent:Connect(function(player, name)
	local passId = type(name) == "string" and TRAIL_PASSES[name] -- { Gold = 0 }
	if not passId or not owns(player, passId) then return end
	-- 기존 트레일 제거 후 templates[name] 복제
end)
```
- **어드민 패스**: HD Admin(Creator Store) Settings 모듈의 `Gamepasses = { [패스ID] = "VIP" }`. 여러 개면 줄 추가. 자신에게만 적용되는 VIP 등급까지만 판매. Settings의 카메라·불필요 객체 삭제, 출처 확인.

## 아바타 의류 판매
- 업로드 요건·수수료는 SKILL.md 표. 영상의 "티셔츠 판매 10 Robux", 70% 수익, 512 이미지 안내는 옛 조건이다.
- 게임 안 판매: 마네킹(Dummy)에 `Shirt.ShirtTemplate` 또는 가슴 Decal(티셔츠), 옆 파트에 `ClickDetector` 또는 ProximityPrompt. 남이 만든 아이템을 팔려면 Game Settings > Security > Allow Third Party Sales.
```lua
local MarketplaceService = game:GetService("MarketplaceService")
script.Parent.ClickDetector.MouseClick:Connect(function(player)
	MarketplaceService:PromptPurchase(player, 0) -- 의류 Asset ID
end)
```
- 저작권 있는 로고·캐릭터 이미지를 쓰지 않는다. 실제 브랜드 광고를 흉내 낸 게시물도 만들지 않는다.

## 홍보 (Ads Manager)
- 13세 이상 + 인증 이메일. 카드 결제는 18세 이상, 그 외는 Robux를 광고 크레딧으로 전환(되돌릴 수 없음). 검수 약 24시간.
- 일일/총예산 설정, 16:9 썸네일 최대 25개. 광고 집행(결제)은 사용자가 직접 승인·실행한다.
- 영상의 교훈: 클릭률이 낮았다(수만 노출, 클릭 70여 회 수준으로 언급). 소액으로 썸네일을 비교한 뒤 예산을 늘린다 (보강). 국가·대상에 맞춰 제목·이미지 언어를 정한다.

## 몰입형 광고 (게임에서 수익)
- 게시자 요건: 공개 게임, 13+, ID 인증 + 2단계 인증, 성숙도 설문 승인, 월 고유 방문 약 2,000.
- 배너: Block 파트(최소 8x4.5, 최대 32x18 studs, Workspace 안) > `AdGui` 추가 > Face 선택, 영상은 `EnableVideoAds`. 같은 면에 다른 AdGui/SurfaceGui 금지, 가리지 않기.
- 포털 광고: Toolbox > Creator Store > Ads의 Portal 템플릿. BasePortal은 위치·크기·회전만 수정.
- 광고가 없거나 대상이 아닌 유저에게는 로고/빈 판이 보인다(정상). 수익은 노출/15초 시청/텔레포트 기준, 다음 달 25일 지급. 광고판을 숨기거나 도배하지 않는다.
