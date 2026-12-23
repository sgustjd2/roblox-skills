---
name: roblox-game-planning
description: "로블록스 게임을 만들기 전 기획: 시장 조사, 검색 키워드 빈자리, 참고 게임 분석, 한 장 기획서, AI(Codex·Claude)에게 줄 개발 명세와 테스트 목록, 첫 출시 범위. market research, keyword, one-pager, game design doc, spec, MVP, incremental, genre"
---
# 게임 기획

## 언제 쓰나
새 게임·새 모드를 시작하기 전, "뭘 만들까"를 정할 때, AI에게 구현을 맡기기 전. 출시 뒤 지표는 `roblox-growth-analytics`, 가격·상품은 `roblox-monetization-design`.

## 1. 장르 고르기
- 반짝 유행보다 **1년 넘게 플레이되는 장르**를 먼저 본다. 유행작은 동시접속이 큰 만큼 비슷한 게임도 한꺼번에 생긴다.
- 혼자 3일~2주에 만들 수 있는 루프: 인크리멘탈(행동 → 재화 → 강화 → 다음 구역), 훔치기(`roblox-steal-game`), 점프맵(`roblox-obby-builder`), 타이쿤(`roblox-tycoon-simulator`), 짧은 방탈출.
- 동시접속 수만 보지 않는다. 같은 1만 명이어도 국가·결제·재방문에 따라 수익과 수명이 다르다(강사 주장, 참고).

## 2. 검색 빈자리 찾기
1. `장르 + 소재` 조합을 3~5개 적는다(예: `+1 Power`처럼 무엇을 얻는지 보이는 말 + 인기 소재).
2. 각 조합을 Roblox 검색에 넣고 첫 화면의 게임을 센다: 비슷한 게임 수, 1위의 동시접속, 마지막 업데이트.
3. 검색은 있는데 첫 화면이 비슷한 게임으로 차 있지 않은 조합을 고른다.
4. 출시 직전에 다시 검색해 확인한다.

타인의 캐릭터·게임 이름을 제목에 빌리지 않는다. 메타데이터가 내용과 다르면 노출이 줄고 IP 문제도 생긴다(`roblox-publishing`). 키워드 유입은 지표를 볼 첫 표본용이며, 장기 성장은 재방문에 달렸다.

## 3. 참고 게임 1~3개 분석
직접 15분 플레이하고 표로 적는다: 반복 행동 / 보상 / 첫 보상까지 초 / 다음 목표가 보이는 방식 / 파는 것 / 내가 다르게 할 것 하나. 구조만 참고하고 이름·그림·맵은 복제하지 않는다.

## 4. 한 장 기획서
```
제목 후보(검색어 포함):
한 줄 설명:
대상(나이·기기):
핵심 루프: 행동 → 보상 → 강화/해금 → 다시
첫 60초에 하는 일:
첫 출시에 꼭 필요한 기능(5개 이하):
나만의 차이 하나:
나중에 할 것(지금 안 만듦):
재방문 이유:           → roblox-retention-systems
팔 것(출시 때 1~2개):  → roblox-monetization-design
출시 판단 지표:
```

## 5. AI에게 줄 개발 명세
"벽 부수기 만들어 줘"로는 숫자를 AI가 지어낸다. 다음을 직접 정해 적는다.
- 규칙의 숫자: 몇 번 치면 깨지는지, 보상량, 강화 비용 증가식, 구역 수.
- 서버가 판정하는 것과 화면만 하는 것(`roblox-security`).
- 저장할 값과 저장 시점, 나갔다 들어오면 어떻게 되는지.
- 예외: 연타, 동시에 두 명, 중간 이탈, 모바일 화면.
- 첫 플레이 퍼널 5단계.
- **테스트 목록**: "벽을 깨면 보상은 한 번만" 같은 문장. 명세의 각 규칙이 테스트 하나가 된다.

작업 순서: 명세 → 한 기능 구현 → Play로 확인 → 커밋 → 다음 기능. AI가 크게 고치기 전에 커밋하고 Place를 따로 저장해 둔다(`roblox-ai-rojo-workflow`).

## 함정
- 첫 출시에 펫·거래·길드까지 넣어 출시를 못 한다.
- 검색 결과를 보지 않고 소재를 정해 유입이 0이다.
- AI가 만든 그대로 올린다. 비슷한 저품질 게임은 노출이 줄 수 있다.

## 검증
기획서의 "첫 60초"를 처음 보는 사람 3명에게 시켜 설명 없이 되는지 본다.

## 출처 (확인일 2026-12-23)
- 공식: [Discovery](https://create.roblox.com/docs/discovery) · [Core loops](https://create.roblox.com/docs/production/game-design/core-loops) · [Onboarding](https://create.roblox.com/docs/production/game-design/onboarding-techniques)
- 제작자 경험담(검증 안 됨): 이승호 [@hvn_studio Threads](https://www.threads.com/@hvn_studio) 2026-11-25 키워드·썸네일 게시물
- 주제 점검에 참고: [패스트캠퍼스 강의 소개 페이지](https://fastcampus.co.kr/biz_online_roblox)의 공개 목차. 강의 영상은 보지 않았다.
