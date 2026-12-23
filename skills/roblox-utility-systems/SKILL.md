---
name: roblox-utility-systems
description: "로블록스 부가 기능: 배고픔, 실제 시간 시계, CCTV, 송금, 플레이타임 순위, 그룹 랭크 태그, 엎드리기, 쉬프트락 키, 음성 채팅, 신규 계정 제한, 세로 화면 문제, 서버/시스템 메시지, 게임 내 영상, 유료 입장, 폰트, HD Admin, ACS, 아바타 편집기. hunger, Robux transfer, VideoFrame, voice chat"
---
# 부가 기능 모음

## 언제 쓰나
완성된 게임 루프에 작은 기능 하나를 붙일 때. 아래 표에서 기능을 찾고 [reference.md](reference.md)의 해당 번호만 읽는다.

관련 스킬: 저장 `roblox-data-progression`, 결제·Robux `roblox-monetization`, 밴·어드민·채팅 말풍선 `roblox-character-systems`, 검증·속도 제한 `roblox-security`, HUD 배치 `roblox-gui-ui`, 총기 설정 `roblox-combat-npc`, 낮밤 조명 `roblox-atmosphere-audio`.

## 기능별 색인
| # | 요청 | 핵심 방법 | 실행 위치 | 주의 |
|---|---|---|---|---|
| 1 | 배고픔 | Player 속성 `Hunger`, 음식 Tool | 서버 Script + HUD LocalScript | 값은 서버만 변경 |
| 2 | 실제 시간 시계 | `DateTime:FormatLocalTime` | LocalScript | 보상 판정은 서버 `os.time()` |
| 3 | CCTV | 카메라 파트 CFrame + `CameraType.Scriptable` | LocalScript | 닫기·사망 때 카메라 복구 |
| 4 | 송금 | **게임 재화**: RemoteEvent + 검증 / **Robux**: 공식 Transfers API | 서버 | 둘을 섞지 않는다 |
| 5 | 플레이타임 순위 | `OrderedDataStore` | 서버 | 최장 1회와 누적을 구분 |
| 6 | 그룹 랭크 태그 | `GroupService:GetRolesInGroupAsync` | 서버 | 옛 `GetRoleInGroup` deprecated |
| 7 | 엎드리기 | 애니메이션 + WalkSpeed/HipHeight | LocalScript | R15와 R6 수치가 다름 |
| 8 | 쉬프트락 키 변경 | `BoundKeys` 값 | LocalScript | 비공식 구조. 달리기 키 변경이 우선 |
| 9 | 음성 채팅 | Experience Settings > Communication | 설정 | 최대 100명, 13세 이상 확인 |
| 10 | 신규 계정 제한 | `Player.AccountAge` | 서버 | 킥보다 기능 제한 |
| 11 | 세로 화면 문제 | `StarterGui.ScreenOrientation = LandscapeSensor` | 속성 | 접속 중에는 PlayerGui 쪽 |
| 12 | 서버/시스템 메시지 | `FireAllClients` + `DisplaySystemMessage` | 서버 → 클라이언트 | 자동 필터 없음 |
| 13 | 게임 내 영상 | SurfaceGui > `VideoFrame` | 속성 | 업로드 2,000 Robux, 동시 2개 |
| 14 | 게임 유료화 | Audience > Access Settings | Creator Hub | 25~1000 Robux, 비공개 서버 불가 |
| 15 | 폰트 추가 | Toolbox Fonts, `Font.fromId` | 속성 | 한글 지원 미확인 |
| 16 | HD Admin | `Settings` 모듈 등급 | 외부 모델 | 권한 목록 점검. 2022년 영상 기준, 최신 구조 미확인 |
| 17 | ACS 2.0.1 | 폴더 이름대로 배치, R6 | 외부 모델 | 새 place에서 먼저. 2022년 영상 기준, 최신 구조 미확인 |
| 18 | 아바타 편집기 | `AvatarEditorService` | LocalScript | 저장 시 계정 아바타가 바뀜 |

## 작업 순서
1. 이 기능이 정말 필요한지 본다. 필요 없는 시스템을 붙이면 저장·보안·모바일 UI 부담만 늘어난다.
2. reference.md의 해당 절을 읽고 Studio 객체(파트, GUI, RemoteEvent)를 만든다.
3. 코드 배치(Rojo): 서버 `src/server/*.server.luau`, 클라이언트 `src/client/*.client.luau`. 예시 프로젝트의 `default.project.json`에는 StarterGui, StarterCharacterScripts, Workspace 매핑이 없다. GUI 안 LocalScript 예제는 `src/client`로 옮기고 `PlayerGui:WaitForChild`로 찾거나 매핑을 추가한다.
4. 기존 `PlayerData`, 알림 UI, RemoteEvent 규칙이 있으면 새로 만들지 않고 거기에 붙인다.
5. 비용이나 계정 설정이 걸린 것(영상 업로드, 유료 입장, Robux 송금)은 사용자가 결정하고 직접 누른다.

## 공통 규칙
- **서버가 정한다**: 허기, 코인, 시간, 순위, 등급은 서버 값만 믿는다. 클라이언트는 요청과 표시만 한다.
- **RemoteEvent 입력**: `type` 확인, 정수·범위 확인, 쿨다운, 대상 재확인. 숫자는 `n % 1 == 0`과 상한으로 NaN·무한대·음수까지 막는다.
- **외부 호출은 `pcall`**: DataStore, GroupService, VoiceChatService, AvatarEditorService, MarketplaceService. 실패하면 혜택을 주지 않는 쪽으로 처리한다.
- **PlayerAdded 뒤 기존 접속자도 처리**한다(`for _, p in Players:GetPlayers()`).
- **외부 모델**(HD Admin, ACS, 영상 설명란 모델): 배포자 확인, 모든 Script에서 `require(숫자)`, `loadstring`, `HttpService`, 낯선 이름/ID를 찾고 새 place에서 먼저 실행한다. 절차는 `roblox-security`.
- 유저가 쓴 글을 남에게 보이면 `TextService:FilterStringAsync`를 거친다.

가장 작은 형태의 검증 패턴:
```lua
-- ServerScriptService Script. 재화·아이템 요청은 모두 이 순서
remote.OnServerEvent:Connect(function(player, targetUserId, amount)
	if type(targetUserId) ~= "number" or type(amount) ~= "number" then return end
	if amount % 1 ~= 0 or amount < 1 or amount > 10_000 then return end
	local target = Players:GetPlayerByUserId(targetUserId)
	if not target or target == player then return end
	-- 쿨다운 → 서버 잔액 확인 → 차감과 지급을 yield 없이 → 저장 (전체: reference.md 4)
end)
```

## 함정·자주 나는 오류
- **배고픔**: 영상 구조는 GUI 안 Script가 값을 깎는다. GUI를 지우거나 바꾸면 규칙도 사라진다. 서버 루프 하나로 옮긴다. 음식은 `Activated` 연타로 두 번 먹히지 않게 잠근다.
- **플레이타임**: 영상 코드는 기록이 없는 첫 접속자에서 `IntValue.Value = nil`이 되어 오류로 멈출 수 있다(화면 코드로 판단, 실행 안 함). `old or 0`을 쓴다.
- **송금**: 클라이언트가 보낸 이름과 금액을 그대로 더하면 음수 송금으로 남의 돈을 뺏을 수 있다. 부계정으로 신규 보상을 모으는 것도 막는다(하루 한도, 계정 나이).
- **CCTV**: 닫기 버튼만 복구 코드를 두면 보는 도중 죽었을 때 카메라가 갇힌다. 멀리 있는 장소는 StreamingEnabled 때문에 비어 보인다.
- **엎드리기**: HipHeight를 고정값 2로 되돌리면 체형이 다른 아바타가 뜨거나 묻힌다. 원래 값을 저장했다가 복구한다.
- **화면 방향**: `LandscapeLeft`로 고정하면 기기를 반대로 든 사람에게 화면이 뒤집힌다. `LandscapeSensor`를 쓴다.
- **메시지**: 영상 코드는 각 클라이언트가 모든 플레이어의 PlayerGui를 돌고, 메시지가 겹치면 사라진다. 자기 GUI만 바꾸고 큐에 넣는다.
- **신규 계정 킥**: 처음 온 이용자를 통째로 잃는다. 상시 적용하지 않는다.
- **영상**: 업로드 심사에서 거절될 수 있으니 길이·형식·권리를 먼저 확인한다.

## 영상 방식과 현재 방식 차이 (2026-12-22 확인)
| 영상 | 현재 |
|---|---|
| `wait()` 루프, `os.date("*t")` 직접 조립 | `task.wait(1)`, `DateTime` 형식 문자열 |
| `Humanoid:LoadAnimation` | `Animator:LoadAnimation` |
| `Player:GetRoleInGroup` | `GroupService:GetRolesInGroupAsync` (역할 여러 개) |
| `SetCore("ChatMakeSystemMessage")` | `TextChannel:DisplaySystemMessage` |
| `TweenPosition`, `TweenSize` | `TweenService` |
| PlayerModule 전체 복사 후 수정 | 런타임에 `BoundKeys`만 변경. 쉬프트락 API 자체가 폐기 진행 중 |
| 음성: 30명 이하, Options > Spatial Voice | 100명 이하, Communication > Enable Voice Chat |
| 비디오: 30초 미만, 3일당 3개(2021 영상은 업로드 불가) | 5분 이하, 하루 20개. 2,000 Robux는 동일 |
| 유료화: Configure Place > Access > Sell access | Audience > Access Settings > Payment, Demo mode 추가 |
| 아바타 편집기 데모 폴더 복사 | 새 예제 장소, `Async` 이름의 메서드 |

## 검증
- 공통: Output 오류 없음, 리셋 후에도 동작, 휴대폰 에뮬레이터에서 버튼이 겹치지 않음.
- 1: 0이 된 뒤 체력 감소, 음식으로 100을 넘지 않음, 부활하면 100.
- 3: 카메라 순환, 닫기, 보는 도중 리셋 → 모두 캐릭터 시점으로 복귀.
- 4: Test > 2 Players. 정상 송금, 자기 자신, 음수, 소수, 잔액 초과, 연타를 시도하고 두 사람 합계가 그대로인지 확인.
- 5: 기록 없는 계정으로 첫 접속, 짧게 플레이하면 최고 기록이 유지됨. 게시된 테스트 place에서 확인.
- 7: 낮은 통로 통과, 천장 아래에서 일어나지 않음, 원래 속도·높이 복구.
- 8: 새 키로 켜지고 Shift로는 안 켜짐, 마우스 휠로 켜지지 않음.
- 9, 13, 14, 18: Studio만으로 확인되지 않는다. 게시 후 조건을 갖춘 별도 계정으로 확인하고, 확인 못 했으면 그렇게 적는다.
- 12: 2명 접속에서 모두에게 1회 표시, 연속 도착이 차례로 표시됨.

## 출처 (채널: 옐롯 Yellot, ✔ 화면 확인)
- ✔ 배고픔 https://youtu.be/ghtOrrZ2vr0
- ✔ 실제 시간 https://youtu.be/uHqImF3hIO4
- ✔ CCTV https://youtu.be/1CncJfowSnE
- ✔ 송금 https://youtu.be/hnx-e15BQ3Q
- ✔ 플레이타임 https://youtu.be/OHrfwz7v7_8
- ✔ 그룹 랭크 태그 https://youtu.be/PhZCP2omkNE
- ✔ 엎드리기 https://youtu.be/PhNwhHYW7P8
- ✔ 쉬프트락 키 https://youtu.be/VAT_ga7r5Ms
- ✔ 보이스챗 https://youtu.be/ulgU2EEwstw
- ✔ 계정 생성일 킥 https://youtu.be/GKUublLF-xY
- ✔ 세로 화면 https://youtu.be/NF4gosA2zio
- ✔ 서버 메시지 https://youtu.be/6fAAZkL9TnY
- ✔ 시스템 메시지 https://youtu.be/ud_OHhm70hs
- ✔ 자작 영상 넣기 https://youtu.be/7_QYVz75wNA
- ✔ 파트에 비디오 https://youtu.be/uJb-KJ5ibrg
- ✔ 유료화 https://youtu.be/I0VRfZQ037Y
- ✔ 폰트 https://youtu.be/9n60ujWqxhI
- ✔ HD Admin https://youtu.be/AGiIvZWHKH4
- ✔ ACS 2.0.1 https://youtu.be/0cCiJT6iv78
- ✔ 아바타 편집기 https://youtu.be/RMle-JRsK1Y

공식 문서 URL은 reference.md 각 절에 있다. 코드 예제와 "예시 프로젝트에 적용"은 직접 보강한 내용이다.
