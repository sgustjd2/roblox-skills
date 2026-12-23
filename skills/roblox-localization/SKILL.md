---
name: roblox-localization
description: "로블록스 게임 번역·다국어: 한글/영문 UI, 자동 번역, 자동 텍스트 캡처, 번역 테이블 CSV, 이미지 번역, 번역 안 됨·글자 잘림. localization, LocalizationService, Translator, AutoLocalize, FormatByKey, LocaleId, MaxVisibleGraphemes"
---
# 번역(로컬라이제이션)

## 언제 쓰나
한국어 게임을 영어 등으로 내보낼 때, 번역이 안 뜨거나 엉뚱하게 뜰 때, 언어별로 글자가 잘릴 때. UI 크기·레이아웃 기본은 `roblox-gui-ui`, 대화창 연출은 `roblox-story-horror`, 게시·공개는 `roblox-publishing`.

Creator Hub 설정은 라이브 게임에 바로 영향을 준다. 토글·업로드·삭제는 사용자 승인 후 진행한다.

## 작업 순서

### 1. 문구를 번역 가능한 모양으로 정리
- 화면 문구 하나 = 번역 항목 하나. `"남은 시간 " .. n .. "초"`처럼 이어 붙이지 말고 `남은 시간 {seconds:int}초`처럼 매개변수로 둔다(어순이 언어마다 다르다).
- 번역하면 안 되는 객체(이름, 퍼즐 낱말, 코드, 플레이어 입력)는 `AutoLocalize = false`. `ProximityPrompt`에도 같은 속성이 있다.
- 항목 대조는 **대소문자를 구분**한다. 긴 문장은 쉼표 하나만 달라도 못 찾으므로 스크립트에서 쓰는 긴 문장은 Key로 찾는다.

### 2. Creator Hub 설정
`게임 > Audience > Localization`
1. **Languages**: Source Language를 실제 제작 언어로 맞춘다(기본값은 계정 언어, 한 개만 가능). `Add Language`로 대상 언어 추가.
2. 언어별 자동 번역 토글: `Experience Strings & Products`(게임 안 글자·상품), `Experience Information`(제목·설명), `Experience Images`(베타).
3. **Settings**: `Capture text from experience UI while users play`(플레이 중 본 글자를 테이블에 추가, 며칠 걸릴 수 있음), `Use Translated Content`(**꺼져 있으면 번역을 넣어도 안 보인다**).
4. `Translate` 버튼 > **Information / Strings / Images / Products** 탭에서 검수. 저장한 수동 번역은 자동 갱신에서 잠긴다.

제목은 고유명으로 통일할지 언어별로 바꿀지 먼저 정한다. 글자가 들어간 아이콘·썸네일은 Information 탭에서 언어별로 올린다.

### 3. Studio에서 바로 수집·일괄 편집
`Window > Localization > Localization Tools`
- `Automatic Text Capture`를 켜고 Play → 화면에 문구를 전부 띄운다. 1~2분 뒤 클라우드 테이블에 들어간다. Studio를 다시 켜면 다시 켜야 한다.
- `Cloud Localization Table > Download` → CSV 편집 → `Update`.

| 열 | 용도 |
|---|---|
| Key | 스크립트가 `FormatByKey`로 찾는 고정 이름 |
| Source | 원문 |
| Context | 같은 원문을 뜻별로 나눌 때 객체 전체 경로(`StarterGui...`) |
| Example | 번역자에게 주는 설명(엔진은 안 씀) |
| `en`, `ja`, ... | 언어 코드 열. 새 언어는 열을 직접 추가 |

제한: 전체 10,000항목, 파일 2MB, 업로드 한 번에 추가·수정 1,000항목. 업로드 전 원본 CSV를 백업한다(보강: 테이블 삭제·교체는 되돌리기 버튼이 없다고 보고 다룬다).

- CSV에서 번역 칸을 지우고 올리면 "번역 안 함"으로 잠긴다.
- CSV에서 원문 행만 지워도 테이블에서 안 지워진다. 포털에서 항목을 지우거나 Studio `Advanced > Replace`를 쓴다(제거 안내 문서에는 행 삭제 후 Update도 적혀 있어 서로 다르다. 올린 뒤 직접 확인).
- 포털에서는 기존 항목의 Key/Context/Example을 못 고친다. CSV로 고친다.

### 4. AI로 초벌 번역할 때
원문만 보내지 말고 Key, 화면 위치, 용어집(고유명·금지 번역), `{매개변수}` 유지 규칙을 함께 준다. 돌려받은 뒤 매개변수 이름과 개수가 원문과 같은지, 버튼 글자 길이가 맞는지 검사하고 사람이 검수한다. 큰 표는 200~500행씩 나눈다(영상 경험치).

## 코드 패턴
화면 글자가 원문 그대로면 코드가 필요 없다(`AutoLocalize`가 처리). 매개변수, 채팅 시스템 메시지, 이미지 ID, 타자기 효과에만 쓴다.

### 번역 도우미 — ModuleScript, `src/client/Localize.luau` (클라이언트 전용)
```lua
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")

local Localize = {}
local translator: Translator? = nil

local function getTranslator(): Translator?
	if translator then return translator end
	local ok, result = pcall(function()
		return LocalizationService:GetTranslatorForPlayerAsync(Players.LocalPlayer)
	end)
	if ok then translator = result else warn("[Localize]", result) end
	return translator
end

-- 원문으로 찾기. context에 실제 라벨을 넘기면 Context 열로 뜻을 구분한다.
function Localize.text(source: string, context: Instance?): string
	local t = getTranslator()
	if not t then return source end
	local ok, result = pcall(t.Translate, t, context or game, source)
	return if ok and result ~= "" then result else source
end

-- Key로 찾기. 없는 Key는 오류가 나므로 fallback을 반드시 준다.
function Localize.key(key: string, args: { [any]: any }?, fallback: string): string
	local t = getTranslator()
	if not t then return fallback end
	local ok, result = pcall(t.FormatByKey, t, key, args)
	return if ok and result ~= "" then result else fallback
end

-- 플레이 중 언어를 바꾸면 스크립트로 넣은 글자·이미지는 직접 다시 그려야 한다.
function Localize.onChanged(redraw: () -> ()): RBXScriptConnection?
	local t = getTranslator()
	return if t then t:GetPropertyChangedSignal("LocaleId"):Connect(redraw) else nil
end

return Localize
```
사용: 라벨의 `AutoLocalize = false`로 두고(번역된 문장이 다시 수집되는 것을 막는다) `Localize.key("HUD_TimeLeft", { seconds = 30 }, "남은 시간 30초")`.

매개변수 서식: `{n:int}`, `{n:fixed}`(소수 2자리), `{n:num}`(천 단위 구분), `{t:shorttime}`, `{t:shortdate}`, `{name:translate}`(값도 테이블에서 번역). 한 항목에 여러 매개변수를 쓰면 서식은 전부 문자열이거나 전부 숫자여야 한다.

### 채팅 시스템 메시지 — LocalScript
`DisplaySystemMessage`는 클라이언트 전용이고 자동 번역되지 않는다. 서버는 문장이 아니라 **Key와 값**을 보내고 받는 사람이 자기 언어로 만든다.
```lua
local TextChatService = game:GetService("TextChatService")
local channels = TextChatService:WaitForChild("TextChannels")
local system = channels:WaitForChild("RBXSystem") :: TextChannel
system:DisplaySystemMessage(Localize.key("SYS_DoorOpen", nil, "출구가 열렸어요"))
```
플레이어 이름 등을 RichText 태그 안에 넣으면 `<`, `>`, `&`를 이스케이프한다(보강).

### 타자기 효과 — 한글·이모지 안전
```lua
local function typewrite(label: TextLabel, translated: string, perChar: number)
	label.AutoLocalize = false
	label.MaxVisibleGraphemes = 0
	label.Text = translated
	local count = 0
	for _ in utf8.graphemes(label.ContentText) do count += 1 end
	for i = 1, count do
		label.MaxVisibleGraphemes = i
		task.wait(perChar)
	end
	label.MaxVisibleGraphemes = -1 -- 전체 표시
end
```
`#text`는 바이트 수라 한글 한 글자가 3이다. `utf8.len`은 코드포인트 수라 결합 문자·이모지에서 어긋난다. `Text`를 한 글자씩 바꾸면 조각 문장이 전부 번역 테이블에 수집된다.

### 이미지·소리
이미지 번역(베타, 한국어 포함 7개 언어)을 쓰거나, CSV의 Source/언어 열에 에셋 ID 숫자를 넣고 `"rbxassetid://" .. Localize.key("IMG_Title", nil, "기본ID")`.

## 함정·자주 나는 오류
- 번역을 넣었는데 원문만 보임: `Use Translated Content` → 라벨 `AutoLocalize` → 원문 철자·대소문자 → 플레이어 언어 설정 순으로 본다.
- 테이블에 이름·숫자·조각 문장이 쌓임: 해당 라벨 `AutoLocalize = false`, Settings에서 기간을 골라 자동 수집 항목 `Clear`(손으로 고친 항목은 남는다).
- "Close"가 "닫기"/"가까운"으로 섞임: Context 열에 객체 경로. Command Bar에서 `print(game:GetService("Selection"):Get()[1]:GetFullName())`로 경로를 얻는다.
- 자동 수집이 안 되는 것: 기본 리더보드·채팅, 플레이어가 가진 도구, 이미지 속 글자, 배지·패스 설명(이것은 Products 탭). `TextBox`는 PlaceholderText만 수집한다.
- 자동 번역은 글자 수 × 언어 수로 월 한도를 쓴다. 이미 수동 번역이 있는 칸은 덮어쓰지 않는다.
- 플레이어 입력 등 실행 중 생기는 글자는 실시간 번역 API(초기 단계, 서버 전용, 변경 가능)가 있다. 요청 제한과 언어 코드를 서버에서 검사한 뒤에만 쓴다.

## 영상 방식과 현재 방식 차이
| 영상 | 현재 |
|---|---|
| roblox.com 만들기 > 로컬리제이션 구성 | Creator Hub > Audience > Localization |
| Plugins 탭 > Localization Tools (2020) | Window > Localization > Localization Tools |
| 서버 Script에서 첫 플레이어의 번역기 사용(시연) | 클라이언트에서 `LocalPlayer` 기준 |
| `GetTranslatorForPlayerAsync` 직접 호출 | `pcall` + 원문 fallback |
| 원문이 영어가 아니면 번역 메시지를 띄움(`LocaleId ~= "en-us"`) | 언어 비교 없이 항상 번역기를 거친다 |
| `utf8.len`으로 타자기 길이 계산 | `utf8.graphemes` |
| "영어로 먼저 만들어라" | 선택 사항. 원문 언어 설정만 정확하면 된다 |

## 검증
1. Studio 테스트에서 플레이어 언어(Player Emulator의 Locale)를 `en-us`, `ko-kr`로 바꿔 각각 Play. 번역이 없는 문구 목록을 적는다.
2. 플레이 중 언어를 바꿔도 스크립트로 넣은 글자가 갱신되는지.
3. 375px 폭과 PC에서 가장 긴 언어로 잘림·겹침 확인.
4. 번역문만 보고 퍼즐이 풀리는지, `{매개변수}`가 그대로 노출되는 문구가 없는지.
5. 번역기 실패(fallback)에서도 게임 진행이 막히지 않는지.

## 출처 (✔ = 화면 확인)
- ✔ Yellot — 한글(영어) 번역 방법 (2021) https://youtu.be/EcsE9I_Rmqg
- ✔ TheDevKing — How to Translate A Game (2020) https://youtu.be/QWdyxoni7aw
- ✔ Mixmaxed — 번역 총정리(러시아어) https://youtu.be/nzlvlx9euxY
- ✔ Roblox Studio Simplified — 자동 번역되는 시스템 메시지 (2024, 음성 없음) https://youtu.be/4-lbZaIkKIo

공식(2026-12-22 확인): https://create.roblox.com/docs/production/localization 와 하위 `automatic-translations`, `add-source-content`, `add-translations`, `remove-content`, `translate-dynamic-content`, `auto-translate-dynamic-content`, `localize-with-scripting`, `image-translations` · 엔진 문서 `TextChannel`, `ProximityPrompt`, `TextLabel.MaxVisibleGraphemes`, `utf8` · Rojo 파일 종류 https://rojo.space/docs/v7/sync-details/
