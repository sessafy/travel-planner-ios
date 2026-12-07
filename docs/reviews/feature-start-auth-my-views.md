# feature/start-auth-my-views 결정 기록

계획 문서: `docs/plans/2026-12-07-start-auth-my-views.md`. 계획의 "결정 사항" 표는 그대로 유효하며,
아래는 구현하면서 더하거나 구체화한 결정이다.

## 확정 결정

| ID | 결정 | 이유 |
|---|---|---|
| D1 | 닉네임 규칙(`NicknameRule`)은 한글 음절 외에 호환 자모(ㄱ-ㅎ, ㅏ-ㅣ)도 허용한다 | 한글 IME 는 조합 중 글자를 자모로 먼저 넣는다. 자모를 막으면 "ㄱ" → "가"로 넘어가는 동안 오류가 깜박인다. 완성되지 않은 자모만 남은 닉네임은 서버 연동 때 서버 검증으로 거른다 |
| D2 | `LaunchPhase` 는 `AppRouter.swift` 안이 아니라 별도 파일로 둔다. `TermsAgreementItem` 도 별도 파일이다 | 타입당 한 파일 규약 (`.claude/rules/swift.md`) |
| D3 | 단계 전환 테스트는 `AppRouterTests` 가 아니라 `AppRouterSessionTests` 에 둔다 | `AppRouterTests` 가 `type_body_length` 를 넘었다 |
| D4 | 새 UI 테스트는 `TravelPlannerSessionUITests`(새 파일) 한 클래스에 둔다. `Label`·`Language`·`Timeout` 은 두 파일이 함께 쓰도록 internal 로 올렸다 | SwiftLint `single_test_class` 가 한 파일에 테스트 클래스 하나만 허용한다. 실행 인자는 `launch(skipOnboarding:extraArguments:)` 로 테스트마다 고른다 |
| D5 | `.buttonStyle(.plain)` 버튼의 행 크기·최소 터치 영역(`frame`·`contentShape`)은 버튼 바깥이 아니라 라벨 안에 둔다(마이의 로그아웃·회원 탈퇴, 약관의 "보기") | 버튼 바깥의 `frame` 은 보이는 행만 넓히고 hit 영역은 글자 크기에 머문다. UI 테스트(로그아웃)가 행 가운데를 눌러 아무 일도 일어나지 않는 것으로 드러났다 |
| D6 | 라우터 문맥은 단계에 묶는다. 탭 문맥은 `.signedIn` 동안만, 로그인 흐름 문맥은 `.signedOut` 동안만 요청을 받는다 | 로그아웃 뒤 늦게 온 탭 push 가 다음 로그인 때 이전 스택으로 보이는 것을 막는다(계획 D14). 탭 라우터를 쓰는 테스트는 `initialPhase: .signedIn` 으로 시작한다 (R1-5) |
| D7 | 약관 목록이 비어 있으면 "동의하고 시작"을 막는다. 필수 항목 없이 선택 항목만 있으면 아무것도 켜지 않아도 허용한다 | 서버가 목록을 주게 되면 빈 목록은 불러오기 실패다. 필수 약관이 없는 목록은 동의할 것이 없는 정상 상태다 (R1-7) |
| D8 | 닉네임 판정 전에 NFC 로 합친다. 입력값 자체는 바꾸지 않고, 서버 연동 때 저장·전송 지점에서 NFC 로 합쳐 보낸다(`NicknameRule` 문서 주석에 적음) | 붙여넣은 NFD 한글(U+1100–U+11FF 자모)이 오류로 보였다. 표시·길이는 이미 음절 단위다. 입력 중 바인딩을 바꾸면 IME 조합이 끊길 수 있다 (R1-3, R2-2) |
| D9 | 글자 수 제한 필드의 접근성 값은 보안 입력이면 원문 없이 글자 수만 읽는다. 값 계산은 `CharacterCountValueModifier.value(text:limit:isSecure:)` 로 떼어 테스트한다 | 원문을 값에 넣으면 VoiceOver 가 비밀번호를 읽는다. 앱에 이 조합을 쓰는 곳이 없어 테스트가 없으면 회귀가 드러나지 않는다 (R1-2, R2-1) |
| D10 | DEBUG 실행 인자 분기는 테스트한다. `initialPhase(arguments:)` 는 유닛 테스트, 탈퇴 계정 차단 시트는 UI 테스트 | 깨져도 스모크가 스플래시 1초 뒤 그대로 통과해 드러나지 않는다 (R1-8) |
| D11 | `TermsAgreementView` 는 `router` 를 받지 않는다(계획 시그니처에서 뺌). "보기" 목적지가 생길 때 다시 받는다 | 쓰지 않는 의존을 들고 있지 않는다 (R1-9) |

## 확인이 필요한 항목

- **아바타 색 5종(시안 대조 필요)**: `avatarBlue`·`avatarYellow`·`avatarGreen`·`avatarOrange`·`avatarGray`
  팔레트 값은 Figma 86:2248 캡처에서 표본을 떠 바랜 정도를 보정한 값이다. `get_design_context` 로 실제 값을 받지 않았다.
  보라는 `brand300` 을 쓴다. 시안 값과 대조해 고친다.
- **글자 수 카운터와 한글 IME**: `AppTextField(characterLimit:)` 는 `text.count` 를 센다. 조합 중인 글자도 한 글자로
  잡히므로 입력 도중 카운터가 한 칸 먼저 오를 수 있다. 시뮬레이터 도구는 텍스트를 붙여넣어 조합을 재현하지 못한다.
  실기기 한글 키보드로 확인한다.
- **닉네임 NFC 전송(서버 연동 때)**: 판정은 NFC 로 하지만 바인딩된 값은 붙여넣은 형태 그대로다.
  저장·전송하는 지점에서 `precomposedStringWithCanonicalMapping` 을 적용한다 (R2-2).
- **스냅샷의 `TextField`**: 스냅샷 렌더러가 `TextField` 를 노란 자리표시로 그린다(기존 한계). 카운터 스냅샷은
  카운터 행만 의미가 있다.

## 라운드 이력

### 라운드 1

- 리뷰 기준 스냅샷: `4f3cc76b57420773982c068342a0a6270018eb2e`

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R1-1 | 반영 | 로그아웃 뒤 마이 탭 버튼을 `waitForNonExistence` 로 기다림 |
| R1-2 | 반영 | `CharacterCountValueModifier` 가 `isSecure` 면 글자 수만 읽음 (D9) |
| R1-3 | 반영 | `NicknameRule.validate` 가 NFC 로 합친 뒤 판정, NFD 입력 테스트 1개 (D8) |
| R1-4 | 반영 | 로그인 흐름 테스트를 `presentModal` 주석 위로 옮기고 지역 라우터 이름을 `signedOutRouter`·`signedInRouter` 로 |
| R1-5 | 반영 | 탭 문맥에 `.signedIn` 가드, 로그아웃 뒤 탭 push 무시 테스트 1개 (D6) |
| R1-6 | 반영 | 햅틱을 피커 바깥 `trigger: selection` 한 곳으로 |
| R1-7 | 반영 | 빈 목록이면 막고 선택 항목만 있으면 허용, 테스트 2개 (D7) |
| R1-8 | 반영 | `AppDelegateLaunchPhaseTests` 2개, 탈퇴 계정 차단 시트 UI 테스트 1개 (D10) |
| R1-9 | 반영 | `TermsAgreementView` 에서 `router` 제거, 호출부 3곳 수정 (D11) |

### 라운드 2

- 리뷰 기준 스냅샷: `da319858a8e4e440686110cc8cb323ce578d198a`

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R2-1 | 반영 | 값 계산을 `CharacterCountValueModifier.value(text:limit:isSecure:)` 로 떼고 `CharacterCountValueTests` 3개 (D9) |
| R2-2 | 반영 | 서버 연동 때 NFC 로 전송한다는 점을 `NicknameRule` 주석과 "확인이 필요한 항목"에 남김 (D8) |
| R2-3 | 반영 | 로그인 → 탭 라우터 받아 둠 → `signOut()` → 늦은 push 순서로 테스트를 바꿈 (D6) |

### 라운드 3

- 리뷰 기준 스냅샷: `b4cfd50c12ee82b04bc7bfc454fc6ecf17888dbb`

| 항목 | 처리 | 한 줄 이유 |
|---|---|---|
| R3-1 | 반영 | 일반 입력 테스트를 접두 확인에서 값 전체 비교로 바꾸고 이름을 `value_일반입력_원문과글자수` 로 |
