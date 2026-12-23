---
name: roblox-purchase-processing
description: "로블록스 결제 처리 코드: 영수증 중복·유실 방지, ProcessReceipt와 BindReceiptHandler, 패스 소유·무료 체험, 구독 갱신·해지, 비공개 서버 구매창, 가격 표시, 결제 테스트. receipt, PurchaseId, UserOwnsGamePassAsync, GetPassOwnershipAsync, subscription"
---
# 결제 처리

## 언제 쓰나
- Robux 결제를 받고 지급하는 코드를 만들거나 "돈은 나갔는데 못 받았다"를 고칠 때.
- 무엇을 팔지는 `roblox-monetization-design`, 저장 모듈은 `roblox-data-progression`, 상점 화면은 `roblox-gui-ui`, 요청 검증은 `roblox-security`.

## 원칙
1. 클라이언트는 구매창만 연다. 지급은 서버가 한다.
2. **지급과 영수증 기록을 같은 데이터에 넣고, 저장에 성공한 뒤에만** 완료로 답한다.
3. 상품은 "효과"가 아니라 **저장되는 권리**를 준다. 부활 상품은 바로 살리지 말고 `reviveTokens += 1`을 저장한 뒤 토큰을 써서 살린다. 도중에 나가도 구매가 남는다.
4. 줄 수 없는 상황이면 구매창을 열기 전에 막는다. 결제된 뒤에는 반드시 줄 수 있어야 한다.
5. `PromptProductPurchaseFinished`로 지급하지 않는다. 구매 성공을 뜻하지 않는다.

## 1. 디벨로퍼 프로덕트

[Receipts.luau](Receipts.luau)를 `src/server/`로, [ReceiptsTests.luau](ReceiptsTests.luau)를 `tests/`로 옮기고 `tests/RunTests.luau` 목록에 등록한다. 하는 일: 데이터 로드 대기(최대 30초) → 영수증 중복 확인 → 지급 → 저장 재시도 → 성공 여부 반환.

`src/server/Shop.server.luau` (게임 전체에 하나)
```lua
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PlayerData = require(script.Parent.PlayerData)
local Receipts = require(script.Parent.Receipts)

local PRODUCTS = { -- 지급 함수는 yield 금지, 성공하면 true
	[0] = function(player, _data) -- 실제 상품 ID
		PlayerData.add(player, "hintTokens", 1)
		return true
	end,
}

local process = Receipts.new({
	products = PRODUCTS,
	getPlayer = function(userId) return Players:GetPlayerByUserId(userId) end,
	getData = function(player) return if PlayerData.isLoaded(player) then PlayerData.get(player) else nil end,
	save = PlayerData.save,
})

MarketplaceService.ProcessReceipt = function(receipt)
	return if process(receipt)
		then Enum.ProductPurchaseDecision.PurchaseGranted
		else Enum.ProductPurchaseDecision.NotProcessedYet
end
```
`PlayerData`의 `DEFAULT`에 `hintTokens = 0`과 `receipts = {}`가 있어야 한다. 로드에 실패한 데이터에 지급하면 저장되지 않으므로 `get`이 아니라 `isLoaded`를 먼저 본다.

### ProcessReceipt와 BindReceiptHandler
| | `ProcessReceipt` | `BindReceiptHandler` (새 방식) |
|---|---|---|
| 등록 | 한 곳에서 한 번. 두 번 넣으면 마지막 것만 동작 | 상품 ID별로 여러 개. 같은 ID를 또 등록하면 오류 |
| 답 | `Enum.ProductPurchaseDecision` | `Enum.ReceiptDecision.Processed` / `NotProcessedYet` |
| 우선순위 | 맞는 핸들러가 없을 때 받는다 | 먼저 받는다 |
| Robux 송금 영수증 | 불가 | 가능 |

기본은 `ProcessReceipt` 하나로 한다. 게임 밖 판매 자격 문서가 `ProcessReceipt`를 기준으로 설명하고, `BindReceiptHandler`만 써도 되는지는 확인하지 못했다. 외부 키트가 이미 `ProcessReceipt`를 쓰고 있어 합치기 어려우면 다음처럼 내 상품만 분리한다.
```lua
MarketplaceService:BindReceiptHandler(Enum.ReceiptType.DeveloperProduct, function(receipt)
	return if process(receipt) then Enum.ReceiptDecision.Processed else Enum.ReceiptDecision.NotProcessedYet
end, { 123, 456 }) -- 이 핸들러가 맡을 상품 ID
```

### 알아야 할 동작
- 아무 처리도 등록하지 않으면 영수증이 **자동 완료**되고 되찾을 수 없다. 상품을 만들기 전에 코드를 먼저 게시한다.
- `NotProcessedYet`을 돌려줘도 시간이 지나 자동으로 다시 불리지 않는다. 같은 사람이 다른 상품을 사거나 다시 접속해야 온다. 그래서 로드 대기와 저장 재시도를 콜백 안에서 한다. 콜백은 오래 기다려도 된다.
- 게임 밖에서 산 상품은 입장 직후, 저장 데이터보다 먼저 온다.
- 완료로 답해도 기록에 실패해 같은 영수증이 다시 올 수 있다. 서버 두 곳에서 동시에 불릴 수도 있다. 그 경우까지 막으려면 **세션 잠금**이 필요하다(`PlayerData`의 `ponytail:` 주석, ProfileStore 등).
- 공식 예제처럼 별도 `PurchaseHistory` 저장소에 기록하고 지급은 메모리에만 하면, 기록 뒤 플레이어 저장이 실패할 때 구매가 사라진다. 같은 데이터에 넣는 이유다.
- `receipts`가 계속 커지면 90일이 지난 항목부터 지운다(기준은 가정). 최근 항목은 재전달될 수 있어 지우지 않는다.
- 지급 함수 중간에 오류가 나면 앞서 바꾼 값은 남는다. 검사를 먼저 하고 바꾸기는 마지막에 몰아서 한다.

## 2. 패스
소유는 **필요할 때마다** 묻고 저장하지 않는다. 결과는 엔진이 캐시한다.
```lua
local MarketplaceService = game:GetService("MarketplaceService")
local Passes = {}

function Passes.has(player: Player, passId: number): boolean -- 체험 중에도 true
	local ok, owned = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, passId)
	return ok and owned == true
end

function Passes.bought(player: Player, passId: number): boolean -- 실제 구매만 true
	local ok, info = pcall(MarketplaceService.GetPassOwnershipAsync, MarketplaceService, player, passId)
	return ok and info.Owned == true
end

return Passes
```
- 시나리오 입장: 서버가 `Start`를 처리할 때 `Passes.has`를 확인한다. 잠긴 버튼을 숨기는 것만으로는 막히지 않는다.
- 구매 직후 반영은 `PromptGamePassPurchaseFinished`(서버)에서 접속 시와 **같은 적용 함수**를 부른다.
- 무료 체험(기본 꺼짐)은 이 이벤트를 `true`로 보내고 게임 한 번이 끝나면 사라진다. 종료 이벤트는 없다. 저장되는 보상을 패스로 주지 말고 프로덕트로 판다.
- 게임 밖에서 산 패스는 접속 중이면 반영에 몇 분 걸릴 수 있다. "구매 확인" 버튼보다 재접속 안내가 확실하다.
- 확인 호출이 실패하면 미보유로 처리하고 다음 확인 때 다시 묻는다. 구매 확인 실패와 미구매를 화면 문구로 구분한다.

## 3. 구독
```lua
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local SUBSCRIPTION_ID = "EXP-0" -- 실제 ID(문자열)

local function refresh(player: Player)
	local ok, status = pcall(MarketplaceService.GetUserSubscriptionStatusAsync, MarketplaceService, player, SUBSCRIPTION_ID)
	if ok then player:SetAttribute("Member", status.IsSubscribed) end -- 실패하면 이전 값 유지
end

Players.PlayerAdded:Connect(refresh)
for _, player in Players:GetPlayers() do task.spawn(refresh, player) end
Players.UserSubscriptionStatusChanged:Connect(function(player, id)
	if id == SUBSCRIPTION_ID then refresh(player) end
end)
```
상태 확인은 서버에서만 된다. 구매창은 클라이언트에서 `PromptSubscriptionPurchase(player, id)`. 해지되면 혜택이 끝나야 하므로 저장하지 않는다. 패스를 구독으로 바꿀 때 기존 패스 구매자는 혜택을 계속 받는다.

## 4. 구매창과 가격 (클라이언트)
```lua
local MarketplaceService = game:GetService("MarketplaceService")
local player = game:GetService("Players").LocalPlayer

local function bindBuy(button: TextButton, id: number, infoType: Enum.InfoType)
	local ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, id, infoType)
	if not ok or not info.IsForSale then
		button.Text = if ok then "판매 안 함" else "가격을 불러오지 못했어요"
		button.Active = false
		return
	end
	button.Text = `{info.PriceInRobux} Robux`
	button.Activated:Connect(function()
		if infoType == Enum.InfoType.GamePass then
			MarketplaceService:PromptGamePassPurchase(player, id)
		else
			MarketplaceService:PromptProductPurchase(player, id)
		end
	end)
end
```
지역·Plus·실험 가격이 사람마다 다르므로 클라이언트에서 읽는다. 비공개 서버는 `PromptVIPServerPurchase(player)`이며, 새로 만드는 것만 되고 이미 가진 서버 입장은 안 된다.

구매 완료 문구는 서버가 지급한 뒤 보낸 신호로 띄운다. 처리 중에는 "구매를 확인하고 있어요. 나가도 다음 접속 때 지급됩니다."

## 5. 문의·환불 대응
- Roblox는 제작자에게 사용자별 프로덕트 구매 기록을 보여주지 않는다. `receipts`의 `PurchaseId`와 시각이 확인 근거다. 매출 자료는 Creator Hub에서 내려받는다.
- 못 받았다는 문의: 재접속 안내 → `receipts`에 기록이 있는지 → 있으면 지급 필드, 없으면 `[Receipts]` 경고 로그 확인. 확인 없이 임의로 지급하지 않는다.
- 패스는 환불되면 소유 확인이 false가 된다. 프로덕트 환불을 게임에 알리는 방법은 찾지 못했다(확인: MarketplaceService 레퍼런스, 프로덕트 문서).
- Creator Hub > Monetization > Shop에 ProcessReceipt 경고가 뜨면 고쳐 게시한 뒤 `Mark as fixed`.

## 검증
1. `tests/`에서 `Receipts` 테스트 통과(중복, 저장 실패, 로드 대기, 퇴장, 겹친 호출).
2. Studio에서 `Studio Access to API Services`를 켜고 테스트 구매(차감 없음) → 지급 → 재접속 후 유지.
3. API 접근을 끄고 구매 → 완료로 답하지 않는다.
4. 구매 직후 바로 나가기 → 다시 들어오면 정확히 한 번 지급돼 있다.
5. 패스 체험 시작 → 임시 혜택만 적용되고 저장 데이터는 그대로다(Studio 체험은 1시간).
6. `ProcessReceipt`를 전체 검색해 대입이 한 곳뿐인지 확인한다.
7. 게시된 게임의 구매는 **실제 결제**다. 사용자가 직접 한다.

## 영상 방식과 차이
| 영상 | 여기 |
|---|---|
| 지급 후 바로 `PurchaseGranted`(Neon Times, GnomeCode) | 저장 성공 후 |
| 부활 상품이 즉시 캐릭터를 되살림 | 토큰 저장 후 사용 |
| 프로필이 생길 때까지 프레임마다 대기(Rileybytes) | 0.5초 간격, 최대 30초 |
| 별도 구매 기록 저장소 + 배포 모듈(Travis Pecoraro) | 플레이어 데이터에 함께 기록. 외부 모듈은 쓰지 않음 |

## 출처 (확인일 2026-12-22)
- 공식: [MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService) · [프로덕트](https://create.roblox.com/docs/production/monetization/developer-products) · [패스와 무료 체험](https://create.roblox.com/docs/production/monetization/passes) · [구독](https://create.roblox.com/docs/production/monetization/subscriptions) · [비공개 서버](https://create.roblox.com/docs/production/monetization/private-servers) · [저장과 구매 시스템](https://create.roblox.com/docs/cloud-services/data-stores/player-data-purchasing)
- 영상(자막만 확인): Travis Pecoraro https://youtu.be/Yq7zJYFvip8 · Rileybytes(앞부분) https://youtu.be/8FIj3gmP5Ls · Neon Times https://youtu.be/3i2KHM26nXk · GnomeCode(앞부분) https://youtu.be/NjxszLjTlbg
