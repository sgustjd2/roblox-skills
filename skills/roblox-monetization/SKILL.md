---
name: roblox-monetization
description: "로블록스 수익화: 게임패스, 디벨로퍼 프로덕트 ProcessReceipt, 기부·팁, 로벅스/코인 상점, 셔츠 판매, 광고 홍보·몰입형 광고, 수수료·정책. keywords: MarketplaceService, game pass, developer product, donation, shop, ads, DevEx"
---
# 수익화

## 언제 쓰나
- 패스·프로덕트·상점·팁·아바타 의류 판매·광고를 만들거나 결제 코드를 점검할 때.
- **무엇을 얼마에 팔지는 `roblox-monetization-design`, 결제 처리 코드는 `roblox-purchase-processing`(테스트 파일 포함)을 먼저 쓴다.** 아래 코드는 짧은 요약이다.
- 관련 스킬: `roblox-data-progression`(PlayerData 필수), `roblox-gui-ui`, `roblox-luau-scripting`.
- 상점(코인)·패스 장착·VIP 태그·의류·광고 상세: [reference.md](reference.md)
- 원칙: 사용자 승인 없이 유료 서비스·계정 작업·공개 출시를 하지 않는다. 패스/프로덕트/광고 생성은 사용자가 직접 한다. 기만적 구매 유도 금지.

## 현재 수익·정책 (2026-12-22 확인, 바뀌므로 사용 전 재확인)
| 항목 | 내용 |
|---|---|
| 패스·프로덕트 | 판매액의 70%가 제작자, 30% 수수료 |
| 패스/프로덕트 타 게임 판매 | 2026-05-30부터 중단. 옛 "남의 패스로 기부" 방식 불가 |
| 유저 간 송금 | Robux Transfers API: 10~500 Robux, 보내는 사람 Roblox Plus 필요, 받는 사람 90% / 게임 10% |
| Premium Payouts | 2025-07부터 Creator Rewards로 대체: Active Spender(60일 내 $9.99 이상 결제)가 하루 첫 3개 게임에서 10분 이상 = 5 Robux, 신규·복귀 유저 첫 $100 구매의 35%(조건 있음) |
| DevEx | 최소 earned 30,000 Robux + 자격 심사(13+). 2026-12-23 문서: 표준 $0.0038, 미국 18+ 일부 $0.0054 |
| 정산 준비 | DevEx 대시보드의 금액은 추정치. 월별 매출·입금 내역을 남겨 둔다. 국내 세금 처리는 **미확인**, 세무 상담 |
| 협업자 배분 | 그룹 게임 + 그룹 Payouts. 비율·기간을 문서로 남긴다. 지급 권한은 최소 인원, 2단계 인증, "계정 확인" 링크를 보내는 피싱 주의 |
| 의류(2D) | 2026-07-14 발표 적용: 업로드 80, 게시 선납 10 Robux, ID 인증·2단계 인증·Plus/Premium 필요. 마켓 판매 30%, 게임 내 판매 30% + 게임 주인 40% |
| 그 밖 | 구독, 유료 입장, 프라이빗 서버, 몰입형 광고 |

## 작업 순서
1. File > Publish to Roblox (게시 전에는 ID를 만들 수 없다).
2. Creator Hub > Creations > 게임 > Monetization > **Passes** > Create pass: 아이콘(512x512 이하), 이름, 설명 > 생성 후 판매 ON·가격 > ⋯ 메뉴에서 Asset ID 복사.
3. Monetization > **Developer Products** > Create: 같은 방식, 가격 1 Robux 이상. ID는 썸네일 ⋯ > Copy Asset ID.
4. 선택 기준: 영구 혜택(2배, VIP, 전용 아이템) = 패스, 반복 구매(코인, 부활, 팁) = 프로덕트.
5. 코드 배치(Rojo): `src/server/Shop.server.luau`(결제 처리, 하나만), `src/client/`에 구매 버튼.

## 코드 패턴

### 구매창 (LocalScript, StarterGui 버튼 아래 또는 `src/client`)
```lua
local MarketplaceService = game:GetService("MarketplaceService")
local player = game:GetService("Players").LocalPlayer

passButton.Activated:Connect(function() -- MouseButton1Click 대신: 터치·게임패드 공통
	MarketplaceService:PromptGamePassPurchase(player, PASS_ID)
end)
productButton.Activated:Connect(function()
	MarketplaceService:PromptProductPurchase(player, PRODUCT_ID)
end)
```
가격 문구는 하드코딩하지 말고 `GetProductInfoAsync(id, Enum.InfoType.GamePass 또는 Product).PriceInRobux`를 pcall로 읽는다. 지역·가격 최적화를 쓰면 클라이언트에서 읽어야 한다.

### 게임패스 지급 (Server Script)
```lua
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local SWORD_PASS = 0 -- 실제 ID
local sword = ServerStorage:WaitForChild("ClassicSword")

local function owns(player, id)
	local ok, result = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, id)
	return ok and result
end

local function grant(player)
	player:SetAttribute("HasSwordPass", true)
	sword:Clone().Parent = player:WaitForChild("StarterGear")
	if player.Character then sword:Clone().Parent = player:WaitForChild("Backpack") end
end

local function onAdded(player)
	if owns(player, SWORD_PASS) then grant(player) end
end
Players.PlayerAdded:Connect(onAdded)
for _, p in Players:GetPlayers() do task.spawn(onAdded, p) end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, id, bought)
	if bought and id == SWORD_PASS and not player:GetAttribute("HasSwordPass") then grant(player) end
end)
```
패스 무료 체험(2026-12부터 켠 패스에 제공)을 켜면 `UserOwnsGamePassAsync`가 체험 중에도 true이고 구매 완료 이벤트도 온다. 영구 보상(재화 지급 등)을 주는 패스는 `MarketplaceService:GetPassOwnershipAsync(player, passId)`의 `Owned`를 확인한다(2026-12-22 공식 문서 확인).

### 디벨로퍼 프로덕트 (Server Script, 게임 전체에서 ProcessReceipt 대입은 한 곳)
```lua
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PlayerData = require(script.Parent.PlayerData)

local PRODUCTS = { -- [productId] = 지급 함수(저장되는 데이터만 바꾼다)
	[0] = function(player) PlayerData.add(player, "coins", 100) end,
}

MarketplaceService.ProcessReceipt = function(receipt)
	local NOT_YET = Enum.ProductPurchaseDecision.NotProcessedYet
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local data = player and PlayerData.get(player)
	local handler = PRODUCTS[receipt.ProductId]
	if not data or not handler then return NOT_YET end

	if not data.receipts[receipt.PurchaseId] then -- 중복 지급 방지
		local ok, err = pcall(handler, player)
		if not ok then warn("[Shop]", err) return NOT_YET end
		data.receipts[receipt.PurchaseId] = os.time()
	end
	-- 지급과 영수증이 같은 테이블로 함께 저장돼야만 완료 처리
	if not PlayerData.save(player) then return NOT_YET end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end
```
- `PromptProductPurchaseFinished`로 지급하지 않는다(구매 성공 보장이 아님).
- 팁 버튼은 `[TIP_ID] = function() end`처럼 지급 없는 프로덕트 + 감사 메시지. 혜택을 준다고 표시했으면 실제로 준다.
- 영수증 테이블은 계속 늘어난다. 구매가 아주 많은 게임은 오래된 항목 정리.

## 함정·자주 나는 오류
- 영상의 CoinBuy 방식(지급 후 바로 `PurchaseGranted`): 저장 실패 시 유료 코인 소실, 플레이어가 없으면 nil 오류, 중복 지급 방어 없음. 위 패턴으로 교체.
- ProcessReceipt를 여러 스크립트에서 대입하면 마지막 것만 동작.
- 제작자는 자기 패스를 이미 보유("이미 보유" 표시). 구매 시험은 인벤토리에서 패스 삭제 후. Studio 구매는 테스트 결제(Robux 차감 없음), 게시된 게임의 구매는 실제 결제.
- 패스 지급을 LocalScript에서 하면 조작 가능. 소유 확인은 항상 서버.
- 확률형(뽑기·럭 부스트, Robux로 산 재화 포함): 구매 전 모든 결과의 확률을 %로 공개(합 100%), 키·티켓은 재화 소비 전에 공개. `PolicyService:GetPolicyInfoForPlayerAsync(player)`의 `ArePaidRandomItemsRestricted`가 true면 차단·숨김 또는 대체 경로. 한국 게임산업법의 확률 공개·환전 금지(영상 2021 설명)는 출시 전 최신 법령 확인.
- 아이템 거래를 만들면 `IsPaidItemTradingAllowed` 확인. 로벅스를 준다고 광고하는 게임("무료 로벅스" 류)은 금지.
- 게임 밖 상점 노출(Listed)은 ProcessReceipt가 올바라야 하고, 노출용 프로모션 패스는 확률형 지급 불가.
- 툴박스 상점·어드민 킷은 백도어 점검(`require(숫자)`, `getfenv`, `loadstring`). 어드민 패스는 남을 죽이거나 킥하는 등급을 팔지 않는다(영상도 VIP 등급까지 권장).

## 영상 방식과 현재 방식 차이
| 영상 (2020~2024) | 현재 |
|---|---|
| 웹사이트 "만들기" > Configure Place > Developer Products | Creator Hub > Creations > 게임 > Monetization |
| 배너 728x90·160x600·300x250 사용자 광고, Robux 입찰 | Ads Manager의 스폰서 광고(썸네일 16:9, 광고 크레딧 또는 카드) |
| `MouseButton1Click:connect` | `Activated:Connect` |
| `game.MarketplaceService` | `game:GetService("MarketplaceService")` |
| `TweenPosition`, `wait()` | `TweenService`, `task.wait()` |
| `UserOwnsGamePassAsync` pcall 없음 | pcall 필수 |
| 지급 후 바로 `PurchaseGranted` | 저장 성공 후에만 |
| 셔츠 판매 70% | 2D 의류 30%(게임 내 판매 시 게임 주인 40% 별도) |
| 프리미엄 페이아웃 | Creator Rewards |
| 패스 생성 웹 "상점" 탭, "체험 패스" | Monetization > Passes |

## 검증 (Studio Play)
1. 버튼 → 테스트 구매창 → 구매: 코인 증가, Output 오류 없음, Stop 후 재접속에도 유지.
2. API 접근 OFF 상태(저장 실패)에서 구매: PurchaseGranted가 나가지 않는다.
3. 패스: 구매 직후 지급, 리스폰 후 유지, 재접속 자동 지급. 인벤토리에서 삭제한 상태에서 미지급.
4. 다른 계정(또는 2클라이언트)으로 소유 없는 흐름 확인. 모바일 에뮬레이터에서 버튼이 화면 안에 있는지 확인.

## 출처 (@YellotStudio, ✔ = 화면 확인)
- ✔ 게임 광고: https://youtu.be/Vhh_BqASP_E
- ✔ 수익 공개(자막 없음, 적용 내용 적음): https://youtu.be/aQYOAobqMPw
- ✔ 기부(팁) 버튼: https://youtu.be/HL1YKB7y_1A
- 터치 상점: https://youtu.be/Kzr90AFMLso
- ✔ 프로덕트 ID: https://youtu.be/goV5fKwxDfE
- 티셔츠 만들기: https://youtu.be/_bnGZTF5B7g
- ✔ 패스·프로덕트 상점: https://youtu.be/mLHo-a5SJRo
- 시뮬레이터 아이템 상점: https://youtu.be/ailekGj_9jQ
- ✔ 기본 상점: https://youtu.be/6cgPGlJly9Y
- 팀 변경 패스: https://youtu.be/hbYghPFk3es
- 키로 상점 열기: https://youtu.be/FICCfNmFLuk
- VIP 태그 패스: https://youtu.be/4qsuuLW_T2A
- 게임 내 셔츠 판매: https://youtu.be/oTLCGPbJu54
- 몰입형 광고 소개: https://youtu.be/1m9jar3BDGs
- ✔ 아이템 패스: https://youtu.be/QT7Jq5j9JzE
- ✔ 몰입형 광고 적용: https://youtu.be/ezOEpmSB7GQ
- ✔ 어드민 패스: https://youtu.be/2fR8hG3dEyM
- ✔ 트레일 패스 상점: https://youtu.be/zb7SF0gfuTQ
- 게임 법규: https://youtu.be/fwzDpV7KkgE
- 수익 6가지: https://youtu.be/omYPk_dKVRo

공식 문서 (2026-12-22 확인)
- https://create.roblox.com/docs/get-started/monetization
- https://create.roblox.com/docs/production/monetization/developer-products
- https://create.roblox.com/docs/production/monetization/passes
- https://create.roblox.com/docs/production/monetization/robux-transfers
- https://create.roblox.com/docs/production/monetization/paid-random-items
- https://create.roblox.com/docs/production/monetization/immersive-ads
- https://create.roblox.com/docs/creator-rewards
- https://create.roblox.com/docs/marketplace/marketplace-fees-and-commissions
- https://create.roblox.com/docs/production/promotion/ads-manager
- https://devforum.roblox.com/t/disabling-cross-game-sales-of-passes-and-dev-products-and-introducing-the-transfers-api/4618396
- https://devforum.roblox.com/t/building-stronger-protections-and-a-more-consistent-marketplace-unifying-2d-and-3d-avatar-item-publishing/4722717
