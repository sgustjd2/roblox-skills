---
name: roblox-escape-puzzles
description: "로블록스 방탈출 퍼즐: 키패드·비밀번호 문, 암호문, 열쇠·키카드 문, 순서 맞추기, 퍼즐 단계·상태, 힌트, 협동, 타이머, 정답 서버 보관. 새 방·퍼즐을 추가할 때. escape room, keypad, code door, keycard, puzzle, hint, co-op"
---
# 방탈출 퍼즐

## 언제 쓰나
- 키패드, 열쇠 문, 순서 장치, 단서·힌트를 만들거나 `PuzzleService`에 단계를 추가할 때.
- `PuzzleService`, `RoomBuilder`, `secrets/Scenario1` 같은 이름은 예시 프로젝트의 구조다. 코드는 포함되지 않으니 자기 게임의 모듈 이름으로 읽는다.
- 관련: 리모트 검증 `roblox-security`, 문 Tween·ProximityPrompt 속성 `roblox-luau-scripting`, 파티·예약 서버 `roblox-round-lobby`, 공포 연출 `roblox-story-horror`, 방 치수 `roblox-interior-building`, 보관·저장되는 아이템 `roblox-inventory-system`.
- 퍼즐 종류별 코드(순서 장치, 열쇠, 한글 암호, 타이머, 협동, 두 번째 방): [reference.md](reference.md)

## 퍼즐 설계 (만들기 전에 표로 적는다)
| 단서 위치 | 플레이어 추론 | 행동하는 물건 | 정답 | 이야기상 이유 | 풀면 열리는 것 |
|---|---|---|---|---|---|

- 단서가 방 안에 모두 있는가. 푼 뒤 "왜 이 답인지" 한 문장으로 말할 수 있는가.
- 단서 → 장치 → 물건 → 다음 장치로 잇는다. 예: 액자 뒤 쪽지 → 시계 → 상자 숫자 → 열쇠 → 문.
- 순서보다 먼저 본 물건은 거짓 단서 대신 평범한 설명을 준다(쪽지를 보기 전 시계는 "낡은 시계").
- 한 방 안에서 입력 방식을 섞는다. 참고 영상의 5개 방: 책장의 튀어나온 책 → 금고 숫자판 / 해시계 시각 → 씨앗 서랍 / 플라스크 순서 → 밸브 압력 → 화로 / 레버 순서 → 큰 시계 / 천체 정렬 → 망원경에서 본 숫자 입력.
- HUD는 현재 방, 목표 한 문장, 찾은 단서, 필요한 물건 칸이면 충분하다. 목표 문장이 답을 말하면 안 된다.
- 색만으로 구분하는 퍼즐은 모양·글자를 함께 쓴다 (보강).
- 역사 소재: 사실은 출처·확인일과 함께 기록하고, 번호·서류·방 구조는 창작으로 표시한다. 수난 장면을 장애물로 만들지 않는다.

## 새 퍼즐(단계) 추가 절차
예: 4단계 "인장 숫자판"을 추가. 번호는 1부터 연속이며 `lastStep = #answers.journal`이 전체 단계 수를 정한다.

1. **설계 승인**: 설계 문서의 퍼즐 표에 단서·정답·사실/창작 구분을 추가하고 승인받는다.
2. **비밀 모듈** `secrets/Scenario1.luau`: `hints[4]`(3개), `solvedMessages[4]`, `wrongMessages[4]`, `journal[4]`, 정답 필드(`sealCode`). 필요하면 `unlocks[4]`. `journal`만 늘리고 `hints`를 빼먹으면 `_snapshot`에서 오류가 난다.
3. **공개 모듈** `src/shared/Scenario1.luau`: `steps[4]`와 `puzzleCount = 4`.
4. **판정** `PuzzleService:_check`:
   ```lua
   elseif step == 4 then
   	local code = payload.code
   	if type(code) ~= "string" or not string.match(code, "^%d%d%d%d$") then
   		return false -- 형식 오류: 패널티 없음
   	end
   	return true, code == self.answers.sealCode
   ```
   코드는 **문자열**로 비교한다. 숫자로 바꾸면 `0908`의 앞 0이 사라진다. 중간 조작(집기, 누르기)이 있으면 `handle`에 action을 추가하고 `s.step` 검사 → ID 허용 목록 → `interactionValidator` → 변경 순서로 쓴다.
5. **프롭** `RoomBuilder.build()`: 치수는 `ASSET_SPECS`, 생성은 `part`, 글자는 `propLabel`(긴 단서는 `sign`의 `ClueText`), 입력은 `interaction(room, "SealPad", "SealPrompt", "번호 입력", "인장함", {})`. 플레이어가 +Z 쪽에 서면 글자는 `Back` 면.
6. **거리 검사** `Main.server`의 `canUseWorldObject`: `session.step == 4`일 때 대상 `SealPad`를 지정한다. 빠지면 항상 `too_far`.
7. **클라이언트** `Main.client`:
   - `bindPrompt`의 이름 목록에 `SealPrompt` 추가(빠지면 눌러도 무반응)
   - `refreshInteractionPrompts`에 `enabled and step == 4`
   - `resolvePrompt`에 창 열기 또는 `submit("Submit", {...})`
   - `setObjective`, `Scenario.luau`의 목표 문구
   - `step > 3`으로 적힌 완료 조건(출구 문, `ExitPrompt`)을 `step > Content.puzzleCount` 기준으로 변경. `buildKeypad`/`openKeypad`는 2단계 전용이므로 제목·제출 단계를 인자로 받게 고친다.
8. **테스트**: 아래 최소 묶음을 `tests/PuzzleServiceTests.luau`에, 프롭 존재·글자 맞춤을 `RoomBuilderTests.luau`에 추가. 3단계가 마지막이라고 가정한 기존 테스트(완료, 엔딩)도 고친다.
   ```lua
   tests["4단계: 형식 오류는 무효, 오답은 진행 안 됨, 정답이면 완료"] = function()
   	local env = newEnv()
   	solveToStep(env, "p", 4) -- solveToStep에 step >= 4이면 3단계를 푸는 줄을 추가
   	expectEqual(env.call("p", "Submit", { code = 1234 }).code, "invalid")
   	expect(env.call("p", "Submit", { code = "0000" }).solved == false, "오답")
   	expect(env.call("p", "Submit", { code = answers.sealCode }).solved, "정답")
   end
   ```
   `정보 누출 방지` 테스트의 금지 문자열에 새 정답을 추가한다.
9. 테스트 Place를 빌드해 Studio에서 시험한다. 정답이 든 테스트 Place는 공유하지 않는다.

## 새 방(시나리오) 추가
현재 코드는 시나리오 하나에 맞춰져 있다. 두 번째 방이 승인되면 [reference.md의 "두 번째 방"](reference.md#두-번째-방)대로 먼저 일반화한다. 순서: 설계 승인 → 공개/비밀 모듈 → 방 빌더 → 서비스 라우팅 → 클라이언트 → `Catalog`의 `playable = true`(맨 마지막) → 테스트. 완성 전에는 허브에 "준비 중"으로 둔다.

## 장치별 선택
| 장치 | 서버가 가지는 것 | 클라이언트가 보내는 것 |
|---|---|---|
| 숫자 키패드 | 정답 문자열 | `{ code = "0908" }` |
| 한글·영문 암호 | 정규화한 정답 | `{ text = ... }` |
| 분류·배치 | 카드→함 표, 현재 배치 | `CollectCard` / `PlaceCard` / `Submit` |
| 선택(묶음, 용의자) | 정답 ID | `{ bundleId = ... }`. 선택지가 적으면 찍기로 풀리므로 마지막 관문으로 쓰지 않는다 |
| 순서 장치(레버, 플라스크) | 정답 순서, 지금까지 누른 순서 | `Press { objectId }` 후 확인 장치에서 `Submit` |
| 열쇠·키카드 | 세션의 소지품 | `UseItem { lockId }` |
| 다이얼·밸브 | 각 다이얼 값 | `Turn { dialId }`. 서버가 +1 하고 값을 돌려준다 |

## 함정
- **클라이언트 판정**: 화면에서 답을 검사한 뒤 인자 없는 RemoteEvent로 문을 여는 방식은 누구나 이벤트만 보내면 열린다.
- **켜고 끄는 9버튼 키패드**: 누른 집합만 보므로 1234와 4321이 같고, 같은 숫자를 두 번 쓸 수 없다. 입력 순서를 문자열로 만든다.
- **랜덤 비밀번호를 Workspace의 IntValue에 저장**: 클라이언트가 값을 읽는다. 매번 바꾸려면 세션에 `string.format("%04d", Random.new():NextInteger(0, 9999))`로 두고 단서 문구도 서버가 보낸다. 예시 프로젝트는 이야기에서 나온 고정 답을 쓴다.
- **문을 서버에서 잠깐 `CanCollide=false`**: 여럿이 있으면 못 푼 사람도 따라 들어간다. 예시 프로젝트는 혼자 하는 사람과 팀의 진행이 따로라 문 연출을 클라이언트에서 한다. 뒤따르는 보상은 서버의 `step`으로 막는다.
- **키카드 이름만 비교**(`hit.Parent.Name == "KeyCard"`): 대소문자 하나로 안 열리고, 닿을 때마다 여러 번 실행된다.
- **순서 장치가 틀리는 즉시 초기화**: 앞에서부터 하나씩 찍어 풀 수 있다. 다 누른 뒤 한 번에 판정한다.
- **방 상태 복원**: `applyState`가 `step > 3`일 때마다 `ExitDoor`를 10스터드씩 올리고, 되돌리는 코드가 없다. 완료 후 `다시 플레이`하면 문이 열린 채 시작하는 것으로 읽힌다(코드 확인, 실행 미확인). 새 장치는 닫힌 CFrame을 저장해 두고 상태에서 목표 위치를 계산한다.
- `workspace:FindFirstChild(name, true)`로 대상을 찾으므로 프롭 이름은 전체에서 하나여야 한다.
- 현장 키패드의 숫자 파트는 장식이다. 실제 입력은 창에서 한다.
- 툴박스의 코드 문·탈출맵 키트는 구조 참고만 한다. 넣는다면 `roblox-3d-assets`의 점검을 거친다.

## 영상 방식과 현재 방식 차이
| 영상 방식 | 여기서 쓰는 방식 |
|---|---|
| LocalScript의 중첩 `if`로 비밀번호 검사 | 서버 문자열 비교 + 잠금 |
| `wait(2)` 후 문 복구 | 상태 기반 Tween, 필요하면 `task.delay` |
| `Touched` + Tool 이름 | ProximityPrompt + 서버의 소지품 검사 |
| 무료 키트의 코드 값 수정 | `secrets` 모듈 |
| 방 폴더마다 Config·Logic을 두고 설정 누락을 Output에 표시 | 비밀/공개 모듈 + `assert`로 누락 즉시 중단 |

## 검증
1. 테스트 Place Play: `Roblox tests passed: N`, 실패 0.
2. 실제 플레이로 처음부터 출구까지. 각 답을 방 안 단서만으로 설명할 수 있다.
3. 오답 5회 → 5초 잠금, 허브로 나갔다 와도 유지. `0908`처럼 0으로 시작하는 답도 통과.
4. 멀리서, 다음 단계 물건을 먼저 조사 → 진행되지 않는다.
5. Client 시점 Explorer에서 ReplicatedStorage·Workspace를 검색해 새 정답이 없다. `rg "<정답>" src/shared src/client` 결과 0.
6. 완료 → 다시 플레이 → 문·표시창·카드가 처음 상태.
7. Test > Clients and Servers 2명: 한 명의 진행·잠금이 다른 사람에게 영향을 주지 않는다.
8. 375px 폭 기기 에뮬레이터에서 숫자판과 닫기 버튼이 화면 안에 있다.

## 출처 (✔ 화면 확인)
- 비밀번호 문 (노페어) https://youtu.be/MvLOLDsc2VY
- 탈출맵 기본 키트 (노페어) https://youtu.be/nhDldFy5xNM
- ✔ 코드 문 키트 (MonkeyDev) https://youtu.be/jpjq3ThCmG0
- 키패드 GUI 문 (No Cap: Studio, 설명란 스크립트 확인) https://youtu.be/aW98PcL6ZG4
- 키카드 문 (Frepzter) https://youtu.be/81XEWfWyPYc
- ✔ 게임 Town 안의 키패드 문, Studio 아님. "모두 누르면 실패"하는 원리만 참고 (Halo) https://youtu.be/sBX8p1w0GgI
- ✔ 퍼즐 방 5개 시연, 음성 없음 (Roblox Dev Team) https://youtu.be/mfYkb8dtCTg
- ✔ 방·퍼즐·소모품 모듈 구조 (LUIZVAG) https://youtu.be/tF26ghl6V2I
- ✔ 방탈출 기획 순서, 웹 게임이라 코드 제외 (바람결 스튜디오) https://youtu.be/sNfrlxFYA5o
- 공식: 클라이언트·서버 경계(프롬프트 거리·활성 상태 재검사) https://create.roblox.com/docs/scripting/security/client-server-boundary (2026-12-22 확인)
