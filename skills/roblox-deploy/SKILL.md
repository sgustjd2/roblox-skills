---
name: roblox-deploy
description: "로블록스 배포 절차: 개발·검증·운영 게임 분리, Rojo 빌드, Open Cloud 자동 게시, GitHub Actions, 서버 재시작, 되돌리기, Config로 기능 켜기, 저장 데이터 변경, 공개 단계, 출시 점검표. deploy, release, CI/CD, rollback, restart servers, ConfigService"
---
# 배포

## 언제 쓰나
- 빌드를 올리고, 검증하고, 공개하고, 문제가 생기면 되돌릴 때.
- 게임 정보·연령 등급·협업·광고 설정은 `roblox-publishing`, 출시 후 지표는 `roblox-growth-analytics`.
- 게시, 공개 전환, API 키 생성, 수수료 납부는 **사용자 승인 후 사용자가 직접** 한다.

## 1. 게임을 나눈다
| 환경 | 내용 | 접근 |
|---|---|---|
| Dev | 최신 `main`. 자유롭게 깨져도 된다 | 비공개(Edit 권한만) |
| Prod | 승인된 태그 빌드 | 공개 |

혼자 만들 때는 둘이면 충분하다. 팀 시험이 잦아지면 Roblox 문서처럼 그 사이에 Stable을 둔다. 같은 게임 안의 플레이스가 아니라 **별도 게임(universe)** 으로 나눈다. 저장 데이터, 상품 ID, Config가 섞이지 않는다.

상품·플레이스 ID는 게임마다 다르다. `game.GameId`로 고르는 표를 한 모듈에 둔다.
```lua
local IDS = {
	[0] = { matchPlace = 0, scenarioPass = 0 }, -- Dev의 GameId
	[1] = { matchPlace = 0, scenarioPass = 0 }, -- Prod의 GameId
}
return assert(IDS[game.GameId] or (game:GetService("RunService"):IsStudio() and IDS[0]), "등록되지 않은 게임입니다")
```

## 2. 배포 한 번의 순서
1. 테스트: `scripts/run-tests.ps1` 통과(Studio를 모두 닫고 실행).
2. 운영 빌드: `rojo build default.project.json --output build/ScenarioEscapeRoom.rbxlx`
3. Dev에 올려 실제 클라이언트로 확인한다: 모바일 1대, 2인 접속, 저장, 텔레포트.
4. 커밋에 태그를 단다(`v0.3.0`). 버전 메모에는 태그와 바뀐 점을 적는다.
5. **승인**을 받고 같은 커밋의 빌드를 Prod에 게시한다.
6. 서버를 재시작한다(4절). 새 서버에 들어가 버전을 확인한다.
7. 30분간 오류 보고와 접속자 수를 본다. 이상하면 되돌린다(5절).

테스트 Place(`test.project.json`)에는 정답 키와 테스트 코드가 있다. **절대 게시하지 않는다.**

Rojo 빌드에는 저장소에 있는 것만 들어간다. Studio에서만 바꾼 조명, `StreamingEnabled` 등은 다음 게시 때 사라진다. 프로젝트 파일의 `$properties`나 `.rbxm`으로 옮긴다.

## 3. 게시 방법
### Studio (첫 게시와 평소)
빌드 파일 열기 → `File > Publish`(버전 메모 필수). 다른 게임을 덮어쓰지 않도록 창에 표시된 게임 이름을 확인한다. 첫 게시는 비공개로 만들어진다.

### Open Cloud (이미 있는 Place 갱신)
[publish_place.py](publish_place.py)는 저장소의 `scripts/`로 옮겨 쓴다. 기본은 **저장만** 하고 `--publish`를 붙여야 라이브에 반영된다. 테스트 Place로 보이는 파일은 거부한다.
```powershell
py scripts/publish_place.py --place-id 123 --file build/ScenarioEscapeRoom.rbxlx
```
- 키: Creator Hub에서 **개인 계정**으로 만든다(그룹 소유 키는 게시 권한을 받을 수 없음). 게시는 `universe` > `publish`, 저장만은 `universe-places` > `write`. 대상 게임 하나로 제한하고 환경변수 `ROBLOX_API_KEY`로만 넘긴다. 저장소·채팅·로그에 남기지 않는다.
- 업로드는 비동기다. 응답을 받았다고 끝이 아니라 작업이 `done`이고 `isPublished`가 true여야 성공이다. 스크립트가 확인한다.
- `EditableImage`, `EditableMesh`, `PartOperation`(Union), `SurfaceAppearance`, `BaseWrap`을 바꿨다면 API로 갱신되지 않으므로 Studio에서 게시한다.
- 파일은 100 MB까지.

### GitHub Actions
PR마다 빌드하고, Prod 게시는 사람이 버튼을 누를 때만 한다. `.github/workflows/place.yml`
```yaml
name: place
on:
  pull_request:
  workflow_dispatch:
    inputs:
      publish:
        description: 라이브에 게시(끄면 저장만)
        type: boolean
        default: false
permissions:
  contents: read
jobs:
  build:
    runs-on: ubuntu-latest
    environment: ${{ github.event_name == 'workflow_dispatch' && 'production' || '' }}
    steps:
      - uses: actions/checkout@v4
      - name: Rojo 7.8.0
        run: |
          curl -fsSL -o rojo.zip https://github.com/rojo-rbx/rojo/releases/download/v7.8.0/rojo-7.8.0-linux-x86_64.zip
          unzip -q rojo.zip rojo && chmod +x rojo
      - run: mkdir -p build && ./rojo build default.project.json --output build/ScenarioEscapeRoom.rbxlx
      - name: 업로드
        if: github.event_name == 'workflow_dispatch'
        env:
          ROBLOX_API_KEY: ${{ secrets.ROBLOX_API_KEY }}
          PLACE_ID: ${{ vars.PLACE_ID }}
          PUBLISH: ${{ inputs.publish && '--publish' || '' }}
        run: python3 scripts/publish_place.py --place-id "$PLACE_ID" --file build/ScenarioEscapeRoom.rbxlx $PUBLISH
```
- `production` 환경에 승인자를 지정하고 키를 그 환경의 secret으로 넣는다. 승인 기능은 저장소 공개 여부와 요금제에 따라 다르니 설정 화면에서 확인한다.
- 예시 프로젝트의 테스트는 Windows Studio가 필요해 여기서는 돌지 않는다. **게시 전 로컬 테스트를 대신하지 못한다.**
- 이 워크플로는 GitHub에서 실행해 보지 않았다. 첫 실행은 Dev에 "저장만"으로 한다.

## 4. 서버 재시작
게시해도 켜져 있던 서버는 옛 버전으로 계속 돈다. Creator Hub > 게임 > Configurations > Server management > 플레이스 선택 > Restart Servers.
- `Restart only servers with outdated versions`를 항상 켠다.
- `Delay server restart`(1~60분)로 풀던 사람에게 시간을 준다. 방탈출은 한 판 길이만큼 준다.
- 저장 형식이 바뀌거나 심각한 오류를 고쳤으면 재시작한다. 문구 수정 정도면 자연히 바뀌게 둔다.

지연 재시작은 서버에 알림이 온다.
```lua
game.ServerRestartScheduled:Connect(function(restartTime: DateTime)
	local minutes = math.max(0, math.ceil((restartTime.UnixTimestamp - os.time()) / 60))
	workspace:SetAttribute("RestartMinutes", minutes) -- 화면은 이 값으로 안내한다
end)
```
안내가 뜨면 새 방 시작을 막고 진행을 저장한다. Roblox 점검 때도 같은 이벤트가 온다.

## 5. 되돌리기
1. Creator Hub > Configurations > Places > 플레이스 > Version History > `Restore`. **복원만으로는 라이브에 반영되지 않는다.**
2. Studio에서 그 플레이스를 열어 게시한다.
3. 옛 버전 서버를 재시작한다.

Git으로는 이전 태그를 다시 빌드해 게시한다. 되돌려도 **저장 데이터는 돌아가지 않는다.** 그래서 저장 형식은 이렇게 바꾼다:
- 필드는 추가만 한다. 이름·뜻을 바꾸거나 지우지 않는다. 기본값이 없는 필드를 읽어도 옛 코드가 멈추지 않아야 한다.
- 꼭 바꿔야 하면 새 필드를 만들고 두 버전이 함께 도는 동안 둘 다 읽는다.
- 배포 직후에는 새 서버와 옛 서버가 섞인다.

## 6. Config로 켜고 끄기
게시와 공개를 분리한다. 새 기능을 꺼진 채로 게시하고, 준비되면 Creator Hub의 Config 값만 바꾼다(반영 약 15초~1분). 서버 스크립트 전용이다.
```lua
local ConfigService = game:GetService("ConfigService")

local function flag(name: string, fallback: boolean): boolean
	local ok, snapshot = pcall(ConfigService.GetConfigAsync, ConfigService)
	local value = if ok then snapshot:GetValue(name) else nil
	return if type(value) == "boolean" then value else fallback
end

local shopEnabled = flag("shop_enabled", false)
```
- 상점, 새 시나리오, 힌트 대기 시간처럼 문제 때 바로 끄거나 바꿀 값에만 쓴다.
- 이미 받은 snapshot은 저절로 바뀌지 않는다. 방을 시작할 때 다시 읽으면 플레이 중 룰이 바뀌지 않는다.
- 정답 키나 비밀 값을 넣지 않는다.
- 값을 사람별로 나눠 비교하는 Experiments는 14~60일이 걸리고 접속자가 많아야 의미가 있다.

## 7. 공개 단계
| 단계 | 대상 | 넘어가는 기준 |
|---|---|---|
| 1. 비공개 | 본인, Edit 권한자 | 테스트 통과, 처음부터 탈출까지 완주 |
| 2. 초기 테스터 | `File > Invite early testers`, 비슷한 나이의 친구 최대 10명 | 설명 없이 완주, 진행 불가 오류 0 |
| 3. 친구 공개 | Public 탭의 Friends | 모바일 확인, 2일간 심각한 오류 없음 |
| 4. 16세 이상 공개 | 연령 확인 이용자 | 등급 설문 첫 질문, 제작자 연령 확인 |
| 5. 전체 연령 | Kids(5~8), Select(9~15) | 전체 설문, 본인 인증, 2단계 인증, 구독 2개월 또는 1,000 Robux 환불형 수수료, 60일 내 참여도 높은 이용자 100명 플레이 |

- 한국 초·중학생이 주 대상이면 5단계 전에는 **대부분 들어올 수 없다.** 출시 일정에 평가 기간을 넣는다. 50,000 Robux 신속 심사가 있지만 권하지 않는다.
- Kids는 Minimal·Mild 등급만 볼 수 있다. 잦은 공포 요소는 등급을 올리므로 공포 시나리오를 같은 게임에 넣으면 역사 시나리오의 대상까지 줄 수 있다. 추가 전에 별도 게임을 검토한다.
- 게시 수수료 환불 조건이 공식 문서끼리 다르다(참여도 높은 이용자 25명 60일 유지 / 자격 획득 90일 뒤). 납부 전 화면 문구를 확인한다.
- 업데이트 게시에도 같은 공개 자격이 적용된다.

## 8. 출시 점검표
- [ ] 운영 빌드이고 테스트 코드·정답 노출이 없다
- [ ] 처음 접속 → 탈출 → 다시 플레이가 PC와 모바일에서 된다
- [ ] 최대 인원이 `roblox-room-rules`의 결정과 같다
- [ ] 저장을 쓴다면: 재접속 유지, 서버 재시작 직전 저장
- [ ] 결제를 쓴다면: `roblox-purchase-processing` 검증 통과, 상품 ID가 Prod용
- [ ] 사실/창작 구분, 출처, 에셋 권리 확인
- [ ] 이름·설명·썸네일이 실제 게임과 같고 미완성 방을 플레이 가능하다고 쓰지 않았다
- [ ] 등급 설문을 실제 내용대로 답했다
- [ ] 되돌릴 태그와 버전 번호를 적어 두었다
- [ ] 문의 창구와 첫 30분 확인 담당을 정했다

## 출처 (확인일 2026-12-22)
- 공식: [게시](https://create.roblox.com/docs/production/publishing/publish-games-and-places) · [업데이트와 재시작](https://create.roblox.com/docs/projects/update-games) · [버전 기록](https://create.roblox.com/docs/projects/version-history) · [Open Cloud 게시](https://create.roblox.com/docs/cloud/guides/usage-place-publishing) · [Rojo 전체 관리 방식](https://create.roblox.com/docs/projects/rojo/fully-managed) · [Config](https://create.roblox.com/docs/production/configs) · [Experiments](https://create.roblox.com/docs/production/experiments) · [Kids와 Select](https://create.roblox.com/docs/production/publishing/kids-and-select) · [콘텐츠 등급](https://create.roblox.com/docs/production/promotion/content-ratings)
- 영상(자막만 확인): 서버 업데이트 https://youtu.be/1i_35RwpVfI — 메뉴 위치가 지금 문서와 다르다(Places > ⋯ → Server management)
