# 약관 재동의 (내 정보 403 `TERMS_NOT_AGREED`)

## 목표

- 탭을 보는 중 내 정보 조회(`GET /members/me`, `MemberRepository.fetchMe()`)가 403 + `code == "TERMS_NOT_AGREED"` 로 실패하면
  탭을 내리고 **로그인 화면 위에 약관 재동의 화면(`LoginRoute.termsAgreement(.reagreement)`, 디자인 03_1.3)** 이 push 된 상태가 된다.
  - "동의하고 시작" 성공 → `completeSignIn()` 으로 탭에 돌아간다. 탭이 새로 만들어져 홈·마이가 내 정보를 다시 불러온다.
  - 뒤로 가기 → 기존 `TermsAgreementViewModel.leave()` 가 로그아웃하고 로그인 화면이 남는다. 만료 토스트는 뜨지 않는다.
- 저장된 세션으로 복원한 직후에도 같다(복원 뒤 첫 `fetchMe` 는 홈 인사말이 부른다).
- `members/me` 의 `TERMS_NOT_AGREED` **만** 재동의로 이어진다. `members/me` 의 다른 403 code, 프로필 변경의 403,
  여행 API 의 403(`NOT_TRIP_PLANNER` 등)은 지금 처리 그대로다. 테스트로 고정한다.
- 리뷰 M1: 탈퇴 직전 `fetchMe` 가 `.termsNotAgreed` 면 **로그인 때 기기에 보관한 가입 경로**로 네이버 여부를 정한다.
  보관한 값이 없을 때만(이 기능 이전 세션) 지금처럼 토큰 없이 탈퇴한다.
- `./.claude/scripts/xcbuild.sh test` 통과(유닛 + UI), SwiftLint error 0.

## 범위 밖

- `ClientMiddleware` 로 모든 403 을 판별하는 방식(이전 계획 B 의 안). 서버 확인 결과 `TERMS_NOT_AGREED` 는 `members/me` 에서만 온다.
- 여행·후보·일정·초대 API 의 403 처리 변경.
- 탭 위 `fullScreenCover` 로 재동의를 띄우는 방식(사용자 결정 R1, 아래 결정 표).
- 재동의 화면 디자인 변경(닫기 버튼 추가 등). 03_1.3 의 뒤로 가기를 그대로 쓴다.
- 마이 화면의 `.termsNotAgreed` → `.failed` 분기 자체(탭이 내려가므로 보이지 않는다). 주석만 고친다.
- 로그인 응답 `termsAgreementRequired` 경로(이미 동작한다).
- 생성 파일(`*.generated.swift`) 편집.

## 전제

구현 세션은 이 문서만 읽는다.

### 환경
- iOS 17.0(`Tuist/ProjectDescriptionHelpers/AppConstants.swift:23`), Swift 6 언어 모드. 새 의존성 없음.
- swift-openapi-runtime 1.12.1. 명세 보정(`Modules/Core/Networking/OpenAPI/openapi-patch.jq` 4번)이 `getMe` 에 403 을
  `ErrorResponse { code, message }` 본문으로 더해 두었다 → 생성 타입에 `Operations.GetMe.Output.forbidden` 이 있고 `body.json.code` 를 읽을 수 있다.
  `updateProfile` 은 403 이 명세에 없어 `.undocumented` 다.

### 사용자가 확정한 서버 사실
- 403 `TERMS_NOT_AGREED` 는 `GET /members/me` 에서만 온다. 다른 API 의 403 은 다른 의미(예: `NOT_TRIP_PLANNER`)일 수 있다.
- 서버는 약관 동의 전에도 탈퇴(`POST /members/me/withdrawal`)를 허용한다(`AuthRepository.withdraw` 문서 주석).

### 지금 코드 (변경 지점)
- `Modules/Core/Data/Sources/RemoteMemberRepository.swift:45-46` — `fetchMe` 의 `.forbidden` 을 code 확인 없이 `.termsNotAgreed` 로 바꾼다.
  `:77-79` 주석 "약관 동의 화면 이동은 getMe 의 403 이 맡는다".
  code 로 나누는 기준 패턴: `RemoteTripRepository.forbiddenError(code:)`(`RemoteTripRepository.swift:249`), `RemoteAuthRepository.swift:100-103`(`try? badRequest.body.json.code`).
- `fetchMe` 호출처(5곳):
  | 위치 | 지금 처리 | 이 계획 후 |
  |---|---|---|
  | `Modules/Features/Home/Sources/HomeViewModel.swift:133-139` 인사말 | 모든 에러 → `nil` | 데코레이터가 신호를 보내 탭이 내려간다. 코드 변경 없음 |
  | `Modules/Features/My/Sources/MyViewModel.swift:33-52` 마이 루트 | `.termsNotAgreed` → `.failed`(42행 주석 "후속 작업") | 신호 → 탭이 내려간다. 주석만 고침 |
  | `Modules/Features/My/Sources/MyProfileEditViewModel.swift:68` 프로필 변경 | `.termsNotAgreed, .unavailable` → 실패 | 신호 → 탭이 내려간다. 코드 변경 없음 |
  | `Modules/Features/My/Sources/MyWithdrawViewModel.swift:41-52` 탈퇴 전 | `.termsNotAgreed` → `provider = nil` | **신호 없음**(데코레이터를 거치지 않은 저장소를 받는다). 보관한 가입 경로 사용(M1) |
  | 세션 복원 직후 | 호출 없음. 복원 뒤 첫 호출은 홈 인사말 | 홈 인사말이 맡는다. 별도 호출을 더하지 않는다(결정 R5) |
- 재동의 화면: `Modules/Features/Login/Sources/TermsAgreementViewModel.swift` — `submit()` 의 `.reagreement` 는 `termsRepository.agree`(POST /terms/agreements),
  성공 시 `onCompleted()`. `leave()` 는 `!didComplete, !isSubmitting, purpose == .reagreement` 일 때 `authRepository.signOut()`.
  `TermsAgreementView.swift:30-37` 이 `.onDisappear { Task { await viewModel.leave() } }`, 제출 중 뒤로 가기 숨김.
  생성: `App/Sources/DI/AppContainer+Login.swift:41-55` — `onCompleted: { session.completeSignIn() }`, `onRestartSignIn: { router.popToRoot() }`.
- 라우터: `App/Sources/Navigation/AppRouter.swift` — `completeSignIn()`(authPath 비움, `presented = nil`, `.signedIn`),
  `signOut()`(`presented = nil`, `paths = [:]`, `selectedTab = .home`, `storedAuthPath = []`, `isReady = false`, `.signedOut`).
  `authPath` 의 setter 는 `phase == .signedOut` 일 때만 반영한다 → 재동의 진입은 `storedAuthPath` 를 직접 쓴다.
  `SessionControlling`(`App/Sources/Navigation/SessionControlling.swift`)은 `AppRouter` 가 채택한다.
- 세션 구독: `App/Sources/DI/AppContainer.swift:168-193` `followSessionStatuses` — `.expired`/`.signedOut` 은 `phase == .signedIn` 일 때만 처리.
  재동의 진입 후(`phase == .signedOut`) `leave()` 의 `.signedOut` 은 무시되어 토스트가 없다(원하는 동작).
- 루트: `App/Sources/Navigation/RootView.swift` — phase switch 와 `.task { followSessionStatuses }`. 주석 64행 "약관 재동의 표시도 이 층에 붙인다",
  `SessionNotices.swift` 문서 주석 "약관 재동의 안내도 같은 객체와 같은 표시 층을 쓴다" → 결정 R1 로 바뀌므로 고친다.
- 인증: `Modules/Core/Data/Sources/RemoteAuthRepository.swift` — `signIn(with:)`(credential 의 `provider` 를 안다), `signOut()`, `withdraw(naverAccessToken:)`.
  `SocialProvider`(Domain)는 raw value 가 없는 enum(`kakao/naver/apple`).
  Keychain: `Modules/Core/Auth/Sources/KeychainTokenStore.swift` — generic password, service = 번들 ID, account `"authTokens"`,
  `AfterFirstUnlockThisDeviceOnly`. 단위 테스트는 없다(AuthSession 은 테스트 대역 저장소로 테스트).
- `AuthRepository` 채택 타입(모두 고친다): `RemoteAuthRepository`, `StubAuthRepository`·`SpyAuthRepository`(DomainTesting),
  `App/Sources/DI/UITestAuthRepository.swift`, `My/Demo/Sources/MyDemoApp.swift`, `My/Sources/MyWithdrawView.swift`(프리뷰),
  `Login/Sources/LoginView.swift`·`TermsAgreementView.swift`(프리뷰), `Login/Tests/TermsAgreementViewModelTests.swift`,
  `Data/Tests/RemoteAuthRepository*Tests.swift`(생성자 인자). 정확한 목록은 구현 중 `grep -rn "AuthRepository {"` 로 다시 확인.

### 알려진 함정
- 플랫폼 조사: 루트에 `fullScreenCover` 를 더하면 이미 떠 있는 시트가 있을 때 표시가 무시·지연될 수 있다. phase 분기를 바꾸면 시트를 가진 뷰가
  계층에서 빠져 충돌이 없다 → 결정 R1 의 근거 중 하나.
- `AsyncStream` 은 소비자가 하나여야 한다. 재동의 신호 스트림의 소비자는 `RootView` 의 `.task` 하나뿐이다.
- 동시 신호(홈과 마이가 함께 403): 소비자가 `@MainActor` 에서 직렬로 처리하고 `requireTermsReagreement()` 가 `phase == .signedIn` 가드로 흡수한다.

## 결정 사항

| ID | 결정 | 선택 | 이유 |
|---|---|---|---|
| R1 | 재동의 표시 방식 | 탭을 내리고(`phase = .signedOut`, 토큰 유지) `authPath = [.login(.termsAgreement(.reagreement))]` | (사용자 결정) 로그인 때 재동의와 같은 화면·같은 뒤로 가기(03_1.3 그대로). 시트 충돌·딥링크 우회가 없다(로그인 전 링크 보류 규칙을 그대로 탄다). 동의 후 탭이 새로 만들어져 실패 상태로 남은 화면이 없다. 대가: 보던 탭 스택이 초기화된다. 이전 계획의 A5("`SessionNotices` 에 재동의 상태를 더한다")는 쓰지 않는다 |
| R2 | 판별 위치 | `RemoteMemberRepository.fetchMe` 의 `.forbidden` 에서 `code == "TERMS_NOT_AGREED"` 일 때만 `.termsNotAgreed`. 다른 code·본문 없음 → `.unavailable` | 서버 사실: 이 operation 에서만 온다. 다른 403 을 재동의로 해석하지 않는다. 기존 `forbiddenError(code:)` 패턴과 같다 |
| R3 | 신호 경로 | App 의 데코레이터 `ReagreementSignalingMemberRepository`(`MemberRepository` 채택)가 `fetchMe` 의 `.termsNotAgreed` 에서만 `AsyncStream<Void>.Continuation` 에 yield 하고 에러는 그대로 던진다. `updateProfile` 은 그대로 위임 | 피처 4곳을 바꾸지 않는다. 피처·`Routing` 에 세션 개념을 넣지 않는 원칙 유지. 여행 저장소는 이 경로에 없어 구조적으로 신호를 못 낸다 |
| R4 | 신호 소비 | `AppContainer` 가 `let termsReagreementRequests: AsyncStream<Void>`(`makeStream(bufferingPolicy: .bufferingNewest(1))`)를 소유. `RootView` 에 두 번째 `.task { await AppContainer.followTermsReagreementRequests(_, session: router) }`, 본문은 `for await _ in requests { session.requireTermsReagreement() }` | `followSessionStatuses` 와 같은 모양이라 `AppContainer*Tests` 에서 가짜 `SessionControlling` 으로 테스트한다. 신호가 여러 번 와도 최신 하나면 된다 |
| R5 | 세션 복원 직후 | 별도 `fetchMe` 를 더하지 않는다. 복원하면 홈이 첫 탭이고 홈 인사말이 `fetchMe` 를 부른다 | 스플래시에 네트워크 대기를 더하지 않는다. 같은 신호 경로를 탄다 |
| R6 | 탈퇴의 `fetchMe` | 데코레이터를 거치지 않은 원본 저장소를 넘긴다(`AppContainer` 의 private 프로퍼티) | 탈퇴하려는 사람에게 약관 동의를 요구하지 않는다(5.1.1(v), 서버가 약관 전 탈퇴 허용) |
| R7 | 가입 경로 보관(M1) | Auth 에 `SignInProviderStore` 프로토콜(`load() -> String?`, `save(String)`, `clear()`, 모두 `async throws`)과 `KeychainSignInProviderStore`(같은 service, account `"signInProvider"`, 같은 접근성). `RemoteAuthRepository` 가 생성자로 받는다 | (사용자 결정) 토큰과 같은 Keychain 이라 재설치 뒤 토큰으로 복원되는 경우에도 함께 남는다. Auth 는 Domain 에 의존하지 않으므로 문자열로 저장하고 Data 가 `SocialProvider` 와 바꾼다 |
| R8 | 보관 시점 | `signIn(with:)` 이 서버 응답 200 을 받으면(가입 필요·세션 시작 모두) `credential.provider` 를 저장. `signOut()`·`withdraw` 성공 뒤 지운다. 저장·삭제 실패는 무시(이유 주석) | 가입(`signUp`)은 직전 `signIn` 의 가입 토큰으로만 이뤄져 같은 제공자다. 실패해도 탈퇴는 토큰 없이 진행하는 지금 동작으로 돌아갈 뿐이다 |
| R9 | Domain 창구 | `AuthRepository` 에 `func signedInProvider() async -> SocialProvider?` 추가(던지지 않음). 기본 구현(extension) 없음 | 탈퇴 뷰모델이 이미 받는 의존. 읽기 실패는 "모름"과 같다. 채택 타입이 빠뜨리면 컴파일이 잡게(이전 계획 A4 와 같은 기준) |
| R10 | 탈퇴 분기 | `catch .termsNotAgreed { provider = await authRepository.signedInProvider() }`. 이후 흐름(네이버면 SDK 토큰) 동일 | M1 해결. 값이 없으면 지금처럼 `nil` |
| R11 | 저장값 형식 | `SocialProvider` ↔ `"kakao"`/`"naver"`/`"apple"`. Data 의 private 매핑(`RemoteAuthRepository` 파일 안 `private extension SocialProvider`). 모르는 값 → `nil` | 생성 타입의 raw value 에 묶으면 명세 변경이 저장 데이터를 깨뜨린다 |

## 변경 계획

각 단계는 독립적으로 빌드가 통과해야 하고, 커밋 하나 분량이다.

### 1. `members/me` 403 은 code 로 판별
- 파일: `Modules/Core/Data/Sources/RemoteMemberRepository.swift`, `Modules/Core/Data/Tests/RemoteMemberRepositoryTests.swift`
- 변경:
  - `case let .forbidden(forbidden)`: `let code = try? forbidden.body.json.code`, `code == MemberErrorCode.termsNotAgreed ? .termsNotAgreed : .unavailable`.
    파일 하단 `private enum MemberErrorCode { static let termsNotAgreed = "TERMS_NOT_AGREED" }`. 주석: 이 operation 에서만 오는 code 라는 서버 사실, 다른 code 는 재동의가 아니다.
  - 78행 주석 갱신: "명세에 403 이 없어 `.undocumented`. 서버는 `TERMS_NOT_AGREED` 를 내 정보 조회에서만 보낸다. 재동의 이동은 `fetchMe` 가 맡는다".
- 테스트:
  - 기존 `fetchMe_forbidden_throwsTermsNotAgreed` → 본문 code `"TERMS_NOT_AGREED"` 로(이름 `fetchMe_forbiddenTermsNotAgreed_throwsTermsNotAgreed`).
  - 새 `fetchMe_forbiddenOtherCode_throwsUnavailable`(code `"CODE"`).
  - 새 `updateProfile_undocumented403_throwsUnavailable`(이미 있으면 생략 — 구현 중 확인).
- 검증: `test -only-testing:DataTests/RemoteMemberRepositoryTests`(타깃 이름은 구현 중 확인).

### 2. 가입 경로 보관 (Auth 저장소 + Data + Domain 창구)
- 파일:
  - 새 `Modules/Core/Auth/Sources/SignInProviderStore.swift`(프로토콜), `KeychainSignInProviderStore.swift`
  - `Modules/Core/Auth/Sources/KeychainTokenStore.swift` — Keychain 읽기·쓰기·삭제를 internal `KeychainItem`(새 파일 `KeychainItem.swift`, `service`·`account` 를 받는 struct)으로 옮겨 두 저장소가 함께 쓴다. 동작·쿼리 값은 그대로
  - `Modules/Core/Domain/Sources/AuthRepository.swift` — `signedInProvider()` 와 문서 주석("로그인한 소셜 제공자. 기기에 보관한 값이라 모르면 `nil`")
  - `Modules/Core/Data/Sources/RemoteAuthRepository.swift` — 생성자 `providerStore: any SignInProviderStore`, R8 저장·삭제, `signedInProvider()`, R11 매핑
  - 채택 타입 전부(전제 목록): 스텁·프리뷰·데모·UI 테스트 대역은 `nil`. `SpyAuthRepository` 는 생성자 인자 `signedInProvider: SocialProvider? = nil`
  - `App/Sources/DI/AppContainer.swift` — `KeychainSignInProviderStore(service: bundleIdentifier)` 조립(`makeAuthSession` 처럼 번들 ID 사용)
  - `Modules/Core/Data/Tests/` — 기존 `RemoteAuthRepository*Tests` 생성자 인자 추가. 메모리 저장소 대역(테스트 타깃 안 `InMemorySignInProviderStore`, actor)
- 테스트(`RemoteAuthRepositoryTests` 등):
  - 세션 시작 로그인 → 저장값 `"naver"`, `signedInProvider() == .naver`
  - 가입 필요 로그인 → 저장됨
  - 로그인 실패(401 등) → 저장 안 됨(이전 값 유지)
  - `signOut()` → 지워짐. `withdraw` 성공 → 지워짐. `withdraw` 실패 → 유지
  - 저장값이 모르는 문자열 → `nil`
  - Keychain 구현은 단위 테스트하지 않는다(기존 `KeychainTokenStore` 와 같음). 리팩터 후 기존 Auth·Data 테스트와 UI 테스트로 회귀 확인
- 검증: 빌드, `test -only-testing:DataTests`, `test -only-testing:AuthTests`(타깃 이름 구현 중 확인).

### 3. 탈퇴는 보관한 가입 경로로 (M1)
- 파일: `Modules/Features/My/Sources/MyWithdrawViewModel.swift`, `Modules/Features/My/Tests/MyWithdrawViewModelTests.swift`
- 변경: R10. 주석을 "약관 미동의 회원은 내 정보를 받을 수 없다. 로그인 때 보관한 가입 경로를 쓰고, 없으면(이전 버전 세션) 토큰 없이 탈퇴한다"로.
- 테스트:
  - 새 `withdraw_termsNotAgreedStoredNaver_sendsNaverToken`: `fetchMe` `.termsNotAgreed` + `SpyAuthRepository(signedInProvider: .naver)` + 네이버 자격 증명 스텁 → `withdraw(naverAccessToken: "<토큰>")`
  - 새 `withdraw_termsNotAgreedStoredKakao_sendsNilToken`
  - 기존 `withdraw_termsNotAgreed_sendsNilTokenWithoutFailure` 는 보관값 없음(`nil`) 분기로 유지(이름 그대로 또는 `..._noStoredProvider_...` 로)
- 검증: `test -only-testing:MyTests/MyWithdrawViewModelTests`.

### 4. 라우터: 재동의로 들어가기
- 파일: `App/Sources/Navigation/SessionControlling.swift`, `AppRouter.swift`, `App/Tests/AppRouterSessionTests.swift`,
  가짜 `SessionControlling` 이 있는 테스트(`App/Tests/AppContainerSessionPhaseTests.swift` 등 — 구현 중 grep)
- 변경:
  - 프로토콜: `func requireTermsReagreement()` + 문서 주석("탭을 보는 중 약관 재동의가 필요해졌다. 토큰은 그대로 두고 로그인 흐름의 재동의 화면으로 간다. 탭이 아니면 아무 일도 하지 않는다").
  - `AppRouter`: `guard phase == .signedIn else { return }`, `signOut()` 과 같은 정리(모달·탭 스택·선택 탭·준비 상태) 후 `phase = .signedOut`,
    `storedAuthPath = [.login(.termsAgreement(.reagreement))]`. 공통 정리는 private 헬퍼로 묶어 `signOut()` 과 공유.
- 테스트(`AppRouterSessionTests`):
  - 탭에서 → `phase == .signedOut`, `authPath == [.login(.termsAgreement(.reagreement))]`, `presented == nil`, 탭 스택 비움, `selectedTab == .home`
  - 스플래시·로그인 화면에서 → 변화 없음
  - 이어서 `completeSignIn()` → `.signedIn`, `authPath` 비움
  - 재동의 진입 뒤 딥링크 → 보류됨(`markReady` 전이라 열리지 않음)
- 검증: `test -only-testing:TravelPlannerTests/AppRouterSessionTests`.

### 5. 신호 데코레이터와 조립
- 파일:
  - 새 `App/Sources/DI/ReagreementSignalingMemberRepository.swift`(R3, `struct`, `Sendable`. `base: any MemberRepository`, `continuation: AsyncStream<Void>.Continuation`)
  - `App/Sources/DI/AppContainer.swift` — 원본 저장소를 `private let unsignaledMemberRepository` 로 두고, `memberRepository` 는 데코레이터.
    `termsReagreementRequests` 스트림 소유(R4). `static func followTermsReagreementRequests(_:session:) async` + 문서 주석.
    클래스 문서 주석의 구현 타입 목록에 데코레이터 추가 여부는 구현 중 판단
  - `App/Sources/DI/AppContainer+My.swift` — 탈퇴 뷰모델에 원본 저장소(R6). 주석으로 이유
  - `App/Sources/Navigation/RootView.swift` — 두 번째 `.task`. 64행 주석을 "약관 재동의는 표시 층이 아니라 단계 전환(`requireTermsReagreement`)으로 보인다"로
  - `App/Sources/Navigation/SessionNotices.swift` — 문서 주석에서 재동의 문장을 R1 에 맞게 고침
  - `Modules/Features/My/Sources/MyViewModel.swift` — 42행 주석만("재동의 이동은 App 이 내 정보 조회 실패에서 맡는다. 이 화면은 곧 내려간다")
- 테스트(새 `App/Tests/ReagreementSignalingMemberRepositoryTests.swift`, `App/Tests/AppContainerTermsReagreementTests.swift`):
  - 데코레이터: `fetchMe` `.termsNotAgreed` → 같은 에러 + 신호 1회 / `.unavailable` → 신호 없음 / 성공 → 신호 없음 /
    `updateProfile` 의 모든 실패(`.unavailable` 등, 원본이 `.termsNotAgreed` 를 던져도) → 신호 없음
  - `followTermsReagreementRequests`: 신호 → 가짜 세션의 `requireTermsReagreement()` 1회 / 신호 2회 → 2회 호출(가드는 라우터 책임, 4단계가 고정)
  - "다른 API 403 은 그대로"의 고정: 1단계(`members/me` 다른 code, 프로필 403) + 이 단계(데코레이터가 `fetchMe` 의 `.termsNotAgreed` 에만 반응) +
    기존 `RemoteTripRepository` 403 code 테스트(변경 없음, 여행 저장소는 데코레이터를 거치지 않음)
- 검증: 빌드, `test -only-testing:TravelPlannerTests/ReagreementSignalingMemberRepositoryTests`, `.../AppContainerTermsReagreementTests`.

### 6. UI 테스트
- 파일: `App/Sources/DI/UITestLaunchArgument.swift`, `UITestMemberRepository.swift`, `UITestTermsRepository.swift`, `AppContainer.swift`(`makeUITestAuth`),
  `App/UITests/TravelPlannerSessionUITests.swift`(또는 새 파일 — 구현 중 판단)
- 변경:
  - 인자 `-UITestTermsReagreementRequired`: 스텁 회원 저장소의 `fetchMe` 가 스텁 약관 저장소의 `agree` 가 불리기 전까지 `.termsNotAgreed`. 두 스텁이 공유하는 상태(작은 actor)는 구현 중 정함
  - 시나리오 (a): 로그인 → 재동의 화면(약관 목록) 보임 → 전체 동의 → "동의하고 시작" → 홈 보임.
    (b): 로그인 → 재동의 화면 → 뒤로 → 로그인 화면, 만료 토스트 없음
  - 접근성 식별자가 없으면 기존 식별자 규칙(`UITestLaunchArgument` 의 `*Identifier`)대로 더한다(구현 중 확인)
- 검증: `test -only-testing:TravelPlannerUITests/TravelPlannerSessionUITests`, 마지막에 전체 `./.claude/scripts/xcbuild.sh test` 와 `swiftlint lint --quiet | grep ': error:'`.

## 테스트 전략

- 판별(R2): `RemoteMemberRepositoryTests` — `TERMS_NOT_AGREED` → `.termsNotAgreed`, 다른 code → `.unavailable`, 프로필 403 → `.unavailable`.
- 신호(R3·R4): 데코레이터 4분기, 구독 함수 2분기.
- 라우터(R1): 진입 3분기 + 완료 + 딥링크 보류.
- 가입 경로(R7~R11): 저장 2, 미저장 1, 삭제 2, 실패 유지 1, 모르는 값 1.
- 탈퇴(R10): 보관 네이버·카카오·없음.
- UI: 동의 성공·뒤로 가기 두 시나리오.
- 고칠 기존 테스트: `RemoteMemberRepositoryTests`(403 본문), `RemoteAuthRepository*Tests`(생성자), 가짜 `SessionControlling` 채택 타입, `AuthRepository` 를 채택하는 테스트 안 타입.

## 위험 요소

| 위험 | 가능성 | 대응 |
|---|---|---|
| 동의 직후 탭이 다시 만들어지기 전에, 동의 전에 보낸 `fetchMe` 의 늦은 403 이 도착해 다시 재동의로 감 | 낮음 | 홈·마이의 요청은 재동의 진입 시 탭이 내려가며 끝나고, 사용자가 동의하기까지 수 초가 걸린다. 보이면 신호에 세대 값을 붙이는 후속 |
| 재동의 화면에서 세션 만료(`.expired`) | 낮음 | 로그인 때 재동의와 같다: `phase != .signedIn` 이라 무시, 제출이 실패 알림 → 뒤로 → 로그아웃 |
| 보던 탭 스택 초기화 | 확정 | 사용자 결정 R1. 약관이 바뀐 드문 경우에만 일어난다 |
| `KeychainTokenStore` 리팩터로 토큰 저장 회귀 | 낮음 | 쿼리 값 그대로 옮긴다. UI 테스트(스텁)는 Keychain 을 쓰지 않으니 시뮬레이터에서 실제 로그인·재시작 복원을 수동 확인 항목으로 남긴다 |
| `AuthRepository` 요구 추가로 채택 타입 누락 | 확정 | 기본 구현이 없어 컴파일러가 모두 찾아 준다 |
| 홈이 첫 탭이 아닌 복원(딥링크로 다른 탭) | 낮음 | 딥링크는 탭이 보인 뒤(`markReady`) 처리되고 그때 홈은 이미 나타나 `fetchMe` 를 불렀다. 다른 탭의 마이·프로필도 같은 신호를 낸다 |

## 롤백

- 5단계(데코레이터 조립)를 되돌리면 재동의 이동이 빠지고 지금 동작(홈 무시, 마이 "다시 시도")으로 돌아간다. 1~4 단계는 남아도 무해하다.
- 2·3단계를 되돌리면 탈퇴는 지금처럼 토큰 없이 진행한다. Keychain 의 `signInProvider` 항목은 남아도 읽는 곳이 없다.

## 구현 중 바뀐 점

| 계획 | 실제 | 이유 |
|---|---|---|
| 데코레이터 이름 `TermsReagreementSignalingMemberRepository` | `ReagreementSignalingMemberRepository` | 테스트 타입 이름이 SwiftLint `type_name`(최대 45자)에 걸렸다 |
| 메모리 가입 경로 저장소를 Data 테스트 타깃 안에 | `AuthTesting/InMemorySignInProviderStore` | `InMemoryTokenStore` 와 같은 자리. 저장소 프로토콜이 Auth 에 있다 |
| `credential.provider` 사용 | Data 의 `RemoteAuthRepository.swift` 안 `private extension SocialCredential { var provider }` | Domain 의 `SocialCredential` 에 제공자 속성이 없었다. Domain 공개 API 를 늘리지 않는다 |
| `AppContainer` 의 원본 회원 저장소 `private` | `internal let unsignaledMemberRepository` + `static func makeMemberRepositories(_:)` | 탈퇴 화면 생성이 다른 파일(`AppContainer+My.swift`)의 extension 이라 `private` 이 안 된다. init 이 `function_body_length`(50줄)를 넘어 조립을 헬퍼로 뺐다 |
| 가짜 `SessionControlling` 은 기존 테스트 파일 안 | `App/Tests/SpySessionControlling.swift` 로 분리, `requireTermsReagreementCount` 추가 | 세션 상태·재동의 구독 테스트가 함께 쓴다. 타입당 한 파일 |
| 데코레이터 테스트에 DomainTesting 스텁 | 테스트 파일 안 `private` 스텁·회원 표본 | App 테스트 타깃은 DomainTesting 에 의존하지 않는다(`App/Project.swift` 를 바꾸지 않는다) |
| UI 테스트 뒤로 가기 | 시스템 식별자 `BackButton` 으로 찾는다 | 로그인 화면에 제목이 없어 뒤로 버튼에 이름이 없다 |
