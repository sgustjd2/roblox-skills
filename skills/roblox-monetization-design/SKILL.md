---
name: roblox-monetization-design
description: "로블록스 과금 설계: 무엇을 얼마에 언제 팔지, 패스/프로덕트/구독/비공개 서버 선택, 방탈출 상품 구성, 가격 정하기, 구매 화면 위치, 지역 가격·가격 실험, 확률형 회피, 상품 기획표. monetization design, pricing, game pass, subscription, private server"
---
# 과금 설계

## 언제 쓰나
- 무엇을 팔지, 얼마에, 어디서 보여줄지 정할 때. 코드를 쓰기 전 단계다.
- 결제 코드는 `roblox-purchase-processing`, 상점 화면은 `roblox-gui-ui`, 수수료·정책 요약과 의류·광고는 `roblox-monetization`, 지표는 `roblox-growth-analytics`.
- 상품 생성·가격 변경·유료 전환은 **사용자 승인 후 사용자가 Creator Hub에서 직접** 한다.

## 1. 상품 종류 고르기
| 파는 것 | 종류 | 이유 |
|---|---|---|
| 한 번 사면 계속 쓰는 것(시나리오 묶음, 꾸미기, VIP) | 패스 | 1회 구매. 환불·체험 종료로 소유가 **끝날 수 있다** |
| 쓰면 없어지는 것(힌트권, 부활권, 후원) | 디벨로퍼 프로덕트 | 반복 구매 |
| 매달 새 혜택이 나오는 것 | 구독 | 매달 줄 콘텐츠가 없으면 하지 않는다 |
| 친구끼리만 하는 공간 | 비공개 서버 | 개발량이 적다. 무료로도 켤 수 있다 |
| 게임 입장 자체 | 유료 입장(25~1,000 Robux) | 유입이 줄고 Xbox 제외, **비공개 서버와 동시 사용 불가** |

판단 순서: 플레이어가 막히거나 아쉬워하는 순간을 찾는다 → 무료로 해결할 길이 있는지 본다 → 그 위에 편의·추가 콘텐츠만 판다.

## 2. 비슷한 게임이 실제로 파는 것
2026-12-22 공개 API 조회. 패스만 보이며 프로덕트·판매량은 알 수 없다. **가격이 있다는 것이 잘 팔린다는 뜻은 아니다.**

| 게임(placeId) | 파는 방식 | 가격(Robux) |
|---|---|---|
| Project: Escape Room (17844293708) | 맵 12개마다 영구 힌트 패스 | 각 25 |
| ESCAPE CLUB (127014048665608) | VIP 회원권 하나 | 273 |
| Crime Scene Detectives (103452856803719) | 사건 장소 해금 / 6인 파티 / 꾸미기 | 79~199 / 119 / 39~79 |
| Unread (101359896195601) | 사건 하나 / 전체 묶음 | 100 / 1,999 |
| Detective Duck (131572543049913) | 무제한 질문 / 스킨·테마 | 139 / 49~199 |
| FNAF: Co-op (12495498157) | 편별 전체 해금 / 10인 로비 | 199 / 249 |

읽을 점: 추리·방탈출은 **콘텐츠 해금, 힌트, 인원 확장, 꾸미기**를 판다. 다른 장르에서 흔한 장비·속도 상품은 퍼즐 풀이와 맞지 않는다.

## 3. 방탈출 상품 구성안 (제안, 승인 전)
| 순서 | 상품 | 종류 | 시작 가격(가정) | 조건 |
|---|---|---|---|---|
| 1 | 비공개 서버 | 비공개 서버 | 무료 또는 소액 | 공개 후 바로 가능 |
| 2 | 꾸미기(수첩 표지, 손전등 색, 칭호) | 패스 | 39~79 | 풀이에 영향 없음 |
| 3 | 추가 시나리오 | 패스 | 79~199 | **완성된 방만** 판다. 첫 시나리오는 무료 |
| 4 | 시나리오 전체 묶음 | 패스 | 낱개 합의 60~80% | 낱개가 3개 이상일 때. 앞으로 나올 방의 포함 여부를 적는다 |
| 5 | 후원 | 프로덕트 | 10 / 50 / 100 | 혜택이 없으면 없다고 적는다 |

협동 방에서는 **방장이 가지고 있으면 일행 전원이 플레이**하게 하는 안을 권한다. 일행 모두에게 구매를 요구하면 친구와 시작하기 어렵다.

### 하지 않는 것
- 정답·필수 단서를 돈으로만 얻게 하기. 지금 무료인 단계별 힌트를 유료로 바꾸기.
- 일부러 불공정한 퍼즐을 만들고 힌트를 파는 것.
- 역사 인물·피해 사실·독립운동을 구매 압박 문구로 쓰기.
- 가짜 할인, 끝나지 않는 카운트다운, "친구가 기다려요" 같은 압박, 닫기 버튼 숨기기.
- 확률형 상품. 확률 공개, `ArePaidRandomItemsRestricted` 처리, 국내법 표시 의무가 생기는데 방탈출에는 얻는 것이 적다. 유료 상점 새로고침과 "몇 번 사면 무료 뽑기"도 확률형이다.
- 다른 플레이어를 방해하는 트롤·점프스케어 상품. 영상(Alex Builds Games)은 공포 게임에서 잘 팔린다고 하지만, 협동 퍼즐과 역사 소재에는 맞지 않는다.

## 4. 가격 정하기
1. 위 표에서 같은 종류의 가격대를 찾아 중간값에서 시작한다.
2. 받는 금액: 정가의 70%. 100 Robux 판매 = 70 Robux, 일반 DevEx 환율 $0.0038로 약 $0.27(획득 30,000 Robux 이상부터 환전, 자격 심사 있음).
3. Plus 구독자는 10~20% 할인받지만 차액은 Roblox가 내므로 제작자 몫은 같다.
4. **지역 가격**: 새 상품은 Managed Pricing에 기본 등록되고 지역에 따라 정가의 30~100%로 표시된다. 후원처럼 금액이 곧 의미인 상품은 제외를 검토한다.
5. **가격 실험**: 최근 30일 거래 약 60,000건 이상이어야 의미 있는 결과가 난다. 신규 게임은 해당 없으니 직접 바꾸고 기간을 나눠 비교한다.
6. 화면 가격은 반드시 API로 읽는다. 지역·Plus·실험 때문에 사람마다 다르다. Managed Pricing의 Dynamic Price Check로 하드코딩을 찾을 수 있다.

구독: Robux는 49 이상, 60일에 한 번만 가격 변경. 현지 통화는 5개 가격대만 되고 일본·대만 등 일부 국가에서 못 산다. 이름은 못 바꾸고, 등급형(브론즈/실버/골드)은 지원하지 않는다. 비공개 서버는 가격을 바꾸면 **기존 구독이 모두 취소**된다.

## 5. 언제 보여주나
| 시점 | 방탈출 적용 |
|---|---|
| 플레이 전(로비) | 시나리오 카드에 "보유 / 가격" 표시. 가장 자연스럽다 |
| 플레이 중 | 띄우지 않는다. 결제창을 여는 동안에도 게임은 멈추지 않는다 |
| 결과 화면 | 다음 시나리오 안내 한 번 |
| 첫 접속 로딩 화면 | 금지. 가치를 판단할 근거가 없다 |

- 결제창은 사용자가 가격이 적힌 버튼을 눌렀을 때만 연다. 창을 겹치지 않는다.
- 구매 뒤 바뀌는 점이 바로 보여야 한다. 이미 산 상품은 "보유 중".
- Roblox 기본 상점은 모든 게임에 자동 생성된다. `MarketplaceService:OpenShop(player)`로 열 수 있으니 상품이 적을 때는 이것부터 쓴다. **패스는 항상 노출되고** 프로덕트만 숨길 수 있으므로 미완성 패스를 미리 만들지 않는다.

영상(Tizzy RBLX, MoseyTube77)의 공통 주장은 "판매 자료와 실제 플레이를 보고, 불편을 푸는 소모품을 추가하라"다. 관찰 방법은 쓸 만하지만 매출 수치는 본인 주장이고 타이쿤 장르다. 소모품 위주 전략은 한 번 풀면 끝나는 방탈출에 그대로 맞지 않는다.

## 6. 상품 기획표 (구현 전에 채운다)
```
이름 / 종류 / 시작 가격:
누가, 어떤 순간에 원하나:
무료 대안:
산 직후 보이는 변화:
협동 방에서 일행에게 미치는 영향:
저장되는 값(필드 이름):
환불·체험 종료 때 처리:
구매창에 적을 설명(사실만):
성공 기준과 되돌릴 기준(구매율, 유지율, 완주율):
```
출시 순서: 무료로 공개 → 완주율·이탈 지점 확인 → 상품 1~2개 → 유지율이 떨어지지 않으면 다음 상품.

## 한국 이용자 (법률 자문 아님, 출시 전 재확인)
- 확률형 아이템은 종류와 종류별 확률을 게임·홈페이지·광고에 표시해야 한다. 최근 3년 연평균 매출 1억원 이하 중소기업 등 예외가 있으나 **개인 제작자 적용은 미확인**이고, Roblox 정책은 매출과 관계없이 공개를 요구한다.
- 2026-10-01 국회를 통과한 게임산업법 개정안은 이용자 불만 처리 의무, 자료 제출 요구, 시정명령 불이행 시 서비스 제한을 담았다. 공포 6개월 뒤 시행이며, 공포일과 Roblox 개별 제작자 적용 여부는 확인하지 못했다.
- 결제 오류 문의에 답할 수 있게 구매 기록과 연락 창구를 마련한다. 미성년자 결제 취소의 처리 기준은 확인하지 못했다.

## 검증
- 모든 상품이 기획표를 채웠고, 무료로 시작부터 탈출까지 가능하다.
- 상품 설명과 실제 혜택이 같다. 미완성 시나리오를 팔지 않는다.
- 다른 지역·Plus 계정에서도 버튼 가격과 결제창 가격이 같다.

## 출처 (확인일 2026-12-22)
- 공식: [수익화 기초](https://create.roblox.com/docs/production/game-design/monetization-foundations) · [상황별 구매](https://create.roblox.com/docs/production/game-design/contextual-purchases) · [패스](https://create.roblox.com/docs/production/monetization/passes) · [프로덕트](https://create.roblox.com/docs/production/monetization/developer-products) · [구독](https://create.roblox.com/docs/production/monetization/subscriptions) · [비공개 서버](https://create.roblox.com/docs/production/monetization/private-servers) · [유료 입장](https://create.roblox.com/docs/production/monetization/paid-access-robux) · [Shop](https://create.roblox.com/docs/production/monetization/shop) · [Managed Pricing](https://create.roblox.com/docs/production/monetization/managed-pricing) · [가격 최적화](https://create.roblox.com/docs/production/monetization/price-optimization) · [Roblox Plus](https://create.roblox.com/docs/production/monetization/roblox-plus) · [확률형](https://create.roblox.com/docs/production/monetization/paid-random-items) · [DevEx](https://create.roblox.com/docs/production/monetization/developer-exchange)
- 법령: [생활법령정보 확률형 아이템](https://www.easylaw.go.kr/CSA/template/hwp/csm/2858/1-2-2-1/parsed/content.view.html) · [법률신문 개정 해설](https://www.lawtimes.co.kr/news/articleView.html?idxno=227672)
- 영상(자막만 확인): Alex Builds Games https://youtu.be/x_SflcuSi1w · Tizzy RBLX https://youtu.be/zoz3PSMqets · MoseyTube77 https://youtu.be/-PoyiiGhoNo · 지역 가격 https://youtu.be/kLqrUdtGE8M , https://youtu.be/wBa4gpkTA1Q
