---
name: roblox-steal-game
description: "훔치기(steal) 장르 만들기: 남의 기지·둥지에서 아이템 가져오기, 들고 이동, 반납, 방어·잠금, 소유권, 둥지 꾸미기 패스. steal a brainrot, steal an egg, base, carry, deposit, lock"
---
# 훔치기 게임

## 언제 쓰나
기지마다 아이템이 있고 서로 가져가는 PvP 수집형. 기지·수입 구조는 `roblox-tycoon-simulator`, 때려서 떨어뜨리기는 `roblox-combat-npc`.

## 루프
아이템 얻기(구매·생성) → 내 기지에서 수입 → 남의 것을 들고 옴(느려짐, 눈에 띔) → 반납하면 내 것 → 더 좋은 수입. 긴장은 **들고 오는 동안 빼앗길 수 있음**에서 나온다.

## 먼저 정할 것
| 항목 | 기본값 |
|---|---|
| 서버 인원 = 기지 수 | 6~8 |
| 동시에 들 수 있는 수 | 1 |
| 들 때 속도 | 70% |
| 떨어뜨리기 | 주인이나 누구든 때리면, 사망 시 |
| 잠금 | 30초, 다시 걸려면 대기 |
| 신규 보호 | 첫 몇 분은 잠금 유지 |
| 주인이 나가면 | 그 아이템은 서버에서 사라지고 저장에는 남는다 |

**저장이 가장 어렵다.** 빼앗긴 것을 저장에 반영하는 시점을 정해야 한다. 반납 순간에 두 사람의 데이터를 함께 바꾸고, 한쪽 저장 실패 때의 복제·소실을 시험한다. 처음에는 "서버 안에서만 빼앗기고 저장은 구매한 것만"이 가장 단순하다. 유료로 산 아이템은 빼앗기지 않게 한다.

## 코드
[StealRules.luau](StealRules.luau)를 `src/server/`로, [StealRulesTests.luau](StealRulesTests.luau)를 `tests/`로 옮긴다. 이 모듈은 소유권만 맡는다.

연결할 때:
- `ProximityPrompt.Triggered`(서버)에서 `take`. 서버에서 거리도 확인한다(`roblox-security`).
- 들기: 아이템 `Massless`, `CanCollide=false`, 캐릭터에 `WeldConstraint`.
- 내 기지의 반납 구역에 들어오면 `deposit`. `Touched` 대신 0.2초 간격 `GetPartBoundsInBox`가 안정적이다.
- `Humanoid.Died`, 피격 → `drop`, `PlayerRemoving` → `remove`. 돌려받은 `itemId`의 모델을 원래 자리로.
- 순간이동 핵: 서버가 들고 있는 동안의 이동 속도를 검사한다.

## 수익화
기지 꾸미기, 잠금 연출, 보관 칸 추가처럼 뺏고 뺏기는 판정을 사지 않는 것. "잠금 시간 늘리기"는 승패를 파는 것이라 무과금이 떠난다. 상품 코드는 `roblox-purchase-processing`.

## 함정
- 소유권을 클라이언트가 바꾼다.
- 두 명이 동시에 집어 복제된다. 서버에서 `carrier`를 먼저 확인한다.
- 들고 있는 채 나가 아이템이 사라진다.
- 초보가 계속 털려 첫 세션에 나간다.
- 인기작의 캐릭터·이름을 베낀다(`roblox-publishing`).

## 검증
테스트 통과 → Server & Clients 3명: 동시 줍기, 들고 사망, 들고 종료, 주인 종료, 잠금.

## 출처 (확인일 2026-12-23)
- 장르 구조와 규칙 기본값은 제안이며 플레이 시험으로 확인해야 한다.
- 주제 점검에 참고: [패스트캠퍼스 강의 소개 페이지](https://fastcampus.co.kr/biz_online_roblox)의 공개 목차. 강의 영상은 보지 않았다.
- 공식: [ProximityPrompt](https://create.roblox.com/docs/reference/engine/classes/ProximityPrompt)
