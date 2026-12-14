# 탈퇴 후 소셜 SDK 토큰 정리 + 세션 만료 안내 (인증 후속 계획 A)

브랜치: `develop`(817155b, PR #15 병합 후)에서 딴 `feat/auth-session-followups`. PR 대상은 `develop`.

## 목표

- 회원 탈퇴가 성공하면 이 기기의 카카오·네이버 SDK 로컬 토큰을 지운다. 다음 네이버·카카오 로그인이 끊긴 토큰 때문에 실패하지 않는다.
  - 탈퇴가 실패하거나 사용자가 네이버 재로그인을 취소하면 SDK 토큰을 건드리지 않는다.
  - Apple 은 지울 클라이언트 토큰이 없어 아무것도 하지 않는다.
- 탭을 보고 있는 중에 토큰 갱신이 거절되어 세션이 만료되면 로그인 화면으로 돌아가면서 "로그인이 만료됐어요 / 다시 로그인해 주세요" 토스트(`AppToast.info`)가 보인다.
  - 토스트는 화면 전환(phase 애니메이션) 중에도 사라지지 않는다.
  - 사용자가 마이에서 직접 로그아웃했을 때는 그 과정에서 `.expired` 가 먼저 와도 토스트를 보이지 않는다.
  - 로그인 화면·스플래시에서 오는 `.expired` 는 지금처럼 무시하고 토스트도 없다.
- 이 계획이 만드는 수신 지점(`followSessionStatuses` + 루트의 세션 안내 객체 + `RootView` 의 phase 분기 바깥 표시 층)을 계획 B(약관 재동의)가 재사용할 수 있다.
- `./.claude/scripts/xcbuild.sh test` 통과(유닛 + UI 테스트).

## 범위 밖

- **계획 B — 약관 재동의(403 `TERMS_NOT_AGREED`)**: OpenAPI `ClientMiddleware` 한 곳에서 403 + 코드를 판별해 세션 이벤트로 내보내고,
  탭 위 `fullScreenCover` 로 `TermsAgreementPurpose.reagreement` 화면을 띄운다(닫기 = 로그아웃, 기존 `TermsAgreementViewModel.leave()` 유지).
  서버 확인 뒤 별도 계획으로 한다. 이 계획은 B 가 붙을 자리만 남긴다(결정 A5).
- **백엔드 확인(사용자가 서버 팀에 직접 확인)**: 여행 API 도 403 `TERMS_NOT_AGREED` 를 보내는지와 명세 반영 여부,
  탈퇴 시 서버가 카카오 unlink·네이버 연결 해제·Apple 토큰 revoke(가이드라인 5.1.1(v))를 하는지. 이 계획은 답을 기다리지 않는다.
- 일반 로그아웃 때 SDK 토큰 정리. 지금처럼 남겨 두어 다음 로그인을 빠르게 한다(결정 A2).
- 만료 외 오류 안내 방식(`.alert`) 변경, 다른 화면의 토스트 도입.
- 생성 파일(`*.generated.swift`) 편집.

## 전제

구현 세션은 이 문서만 읽는다.

### 환경
- iOS 17.0 / Swift 6 언어 모드. kakao-ios-sdk 2.30.0, naveridlogin-sdk-ios-swift 5.2.1(`NidThirdPartyLogin`).
  SDK 소스는 `Tuist/.build/checkouts/` 에 있다(시그니처를 다시 확인할 때 여기서 본다).

### SDK API (소스에서 확인함)
| 심볼 | 동작 | 위치 |
|---|---|---|
| Kakao `UserApi.shared.logout(completion: (Error?) -> Void)` | 서버 로그아웃 호출. **성공·실패와 무관하게 로컬 토큰을 지운다** | KakaoSDKUser `UserApi.swift:266` |
| Kakao `TokenManager.manager.deleteToken()` | 로컬만 삭제. `@_documentation(visibility: private)` 라 쓰지 않는다(결정 A1) | `TokenManager.swift:66` |
| Naver `NidOAuth.shared.logout()` | 클라이언트 토큰만 삭제, 동기 | `NidOAuth.swift:150` |
| Naver `NidOAuth.shared.disconnect(callback:)` | 서버+클라이언트 삭제. 쓰지 않는다(서버가 연결 해제를 맡는다) | `NidOAuth.swift:161` |

- 탈퇴 뒤 카카오 `logout` 의 서버 호출은 이미 끊긴 토큰이라 실패할 수 있다. 로컬 삭제는 그래도 되므로 에러는 무시한다(주석 필수).
- 두 SDK 콜백은 `@Sendable` 도 isolation 도 명시돼 있지 않다. 기존 어댑터처럼 `SDK` 구조체의 `@MainActor` 클로저 안에서 부르고 결과만 `@Sendable` 클로저로 넘긴다.

### 변경 지점 (현재 코드)
- Domain 프로토콜 `Modules/Core/Domain/Sources/SocialCredentialProviding.swift:10-13` — `Sendable`, 메서드는 `@MainActor credential(for:)` 하나.
- 채택 타입(모두 고친다):
  - `App/Sources/SocialLogin/KakaoCredentialProvider.swift` — `@MainActor final class`. `SDK` 구조체(`:101-124`)에 `loginWithKakaoTalk`·`loginWithKakaoAccount`·`handleURL` 클로저, `.live` 정적 값.
  - `App/Sources/SocialLogin/NaverCredentialProvider.swift` — 같은 모양. `SDK`(`:63-`)에 `canUseNaverApp`·`requestLogin`·`handleURL`.
  - `App/Sources/SocialLogin/AppleCredentialProvider.swift` — `NSObject` 서브클래스, SDK 구조체 없음.
  - `App/Sources/SocialLogin/SocialCredentialRouter.swift` — `[SocialProvider: any SocialCredentialProviding]` 로 라우팅하는 struct.
  - `App/Sources/DI/UITestSocialCredentialProvider.swift` (DEBUG).
  - `Modules/Core/Domain/Testing/Sources/StubSocialCredentialProvider.swift` — struct, 테스트·데모 공용.
  - 프리뷰 스텁: `Modules/Features/My/Sources/MyWithdrawView.swift:170` `PreviewCredentialProvider`, `Modules/Features/Login/Sources/LoginView.swift:161` 같은 이름.
  - 테스트 안 채택: `Modules/Features/Login/Tests/LoginViewModelTests.swift`.
- 탈퇴: `Modules/Features/My/Sources/MyWithdrawViewModel.swift:35-69` `withdraw()`. 성공(`authRepository.withdraw` 가 던지지 않음) 뒤 아무것도 하지 않는다.
  화면은 `MyWithdrawView.swift:119-120` 에서 `Task { await viewModel.withdraw() }`(비구조 Task)로 부르므로 화면이 사라져도 이어서 실행된다.
  `RemoteAuthRepository.withdraw` 는 204 면 `session.signOut()` 으로 `.signedOut` 을 먼저 알리고 돌아온다.
  `fetchMe` 가 `.termsNotAgreed` 면 `provider = nil` 로 탈퇴를 계속한다(가입 경로 모름).
- 세션 만료 전파: `AuthSession.expireSession()`(`Modules/Core/Auth/Sources/AuthSession.swift` 약 `:243`)이 `.expired` 를 방송 →
  `RemoteAuthRepository.sessionStatuses()` 가 `SessionStatus` 로 전달 → `App/Sources/DI/AppContainer.swift:163-186` `followSessionStatuses`
  가 `phase == .signedIn` 일 때 `session.signOut()`. `.expired` 와 `.signedOut` 을 같은 분기로 다룬다.
- 로그아웃 중 `.expired` 선행: `Modules/Core/Data/Sources/RemoteAuthRepository.swift` `signOut()` 위 주석(약 `:128-132`).
  access token 이 만료된 채 로그아웃하면 서버 로그아웃 호출 중 갱신이 거절되어 `.expired` 가 먼저, 이어서 `.signedOut` 이 온다.
- 로그아웃 진입: `App/Sources/DI/AppContainer+My.swift:19-23` `makeMyView` 의 클로저 → `:52-58` `signOut(_:)`.
- 루트: `App/Sources/Navigation/RootView.swift:18-55`. `ZStack { switch router.phase }` 바깥에 `.task`(구독)와 `.sheet`/`.fullScreenCover` 가 붙어 있다.
  표시 층을 같은 자리(switch 바깥)에 붙이면 phase 전환에 사라지지 않는다.
- `SessionControlling`(`App/Sources/Navigation/SessionControlling.swift`): `phase`, `finishSplash`, `completeSignIn`, `signOut`. 이 계획에서는 바꾸지 않는다.
- 토스트: `Modules/Core/DesignSystem/Sources/Overlays/AppToast.swift` — `AppToast.info(_:message:)`, `View.appToast(_ binding: Binding<AppToast?>, placement:)`,
  `AppToastQueue`(앱 전역 하나를 두라는 문서 주석). 기능 화면 사용 예는 `Modules/Features/Trip/Sources/TripClipboard.swift` 하나(`@Observable` 객체의 `toast` 를 `Bindable` 로 바인딩).
- 문자열: App 카탈로그 `App/Resources/Localizable.xcstrings`. `RootView` 는 `String(localized: "여행 만들기")`(main bundle)로 읽는다.
- UI 테스트 스텁: `App/Sources/DI/UITestAuthRepository.swift`(actor, 첫 상태 `.signedOut`, `publish(_:)` 로 모든 구독자에게 보냄),
  `UITestMemberRepository.swift`, `UITestLaunchArgument.swift`, 조립은 `AppContainer.makeUITestAuth(arguments:)`(`AppContainer.swift:194-`).

### 기존 테스트가 고정한 동작
- `App/Tests/AppContainerSessionPhaseTests.swift:45-83` — `.expired` 면 `signOut`, 로그인 화면에서의 `.signedOut` 무시, 이후 `.signedIn` 은 탭을 열지 않음. 스파이 `SpySessionControlling`(`:111-119`).
- `App/Tests/AppRouterSessionTests.swift` — `signOut`/`completeSignIn` 전환.
- `Modules/Features/My/Tests/MyWithdrawViewModelTests.swift` — termsNotAgreed 시 nil 토큰 탈퇴(`:81`), 취소·실패 분기.
- `App/Tests/KakaoCredentialProviderTests.swift`, `NaverCredentialProviderTests.swift` — `SDK(...)` 를 직접 만든다. 필드가 늘면 초기화 코드를 고쳐야 한다.
- `App/UITests/TravelPlannerSessionUITests.swift` — 로그아웃→로그인, 탈퇴 계정 시트.

## 결정 사항

| # | 결정 | 선택 | 이유 |
|---|---|---|---|
| A1 | 카카오 로컬 토큰 정리 API | `UserApi.shared.logout` | 공개 API. 서버 호출이 실패해도 로컬 토큰을 지운다. `deleteToken()` 은 문서상 비공개라 바뀔 위험(사용자 결정) |
| A2 | 정리 시점 | 탈퇴 성공 뒤에만. 일반 로그아웃은 그대로 | 로그아웃 뒤 재로그인을 빠르게 유지. 문제는 서버가 연결을 끊는 탈퇴에서만 생긴다 |
| A3 | 정리 대상 | 설정된 **모든** 제공자의 로컬 토큰 | `fetchMe` 가 `.termsNotAgreed` 면 가입 경로를 모른다. 다른 제공자 토큰도 탈퇴한 계정 것이라 남길 이유가 없다 |
| A4 | Domain 창구 | `SocialCredentialProviding` 에 `@MainActor func clearLocalTokens() async` 추가(던지지 않음) | 탈퇴 뷰모델이 이미 이 의존을 받는다. 최선을 다하는 정리라 실패를 화면에 알리지 않는다. 기본 구현(extension)은 두지 않는다 — 채택 타입이 빠뜨리면 컴파일이 잡게 |
| A5 | 만료 안내 수신 지점 | App 에 `@MainActor @Observable final class SessionNotices`(새 파일 `App/Sources/Navigation/SessionNotices.swift`)를 두고 `AppContainer` 가 하나 소유. `followSessionStatuses` 가 이를 받아 `toast` 를 채운다 | 피처·`Routing` 에 세션 개념을 넣지 않는 기존 원칙 유지. 계획 B 는 같은 객체에 재동의 상태를 더하고 같은 구독/표시 층을 쓴다 |
| A6 | 만료 안내 형태 | `AppToast.info("로그인이 만료됐어요", message: "다시 로그인해 주세요")`, 위쪽(기본 placement), `RootView` 의 phase switch 바깥에 `.appToast(...)` | 할 일이 "다시 로그인"뿐이라 HIG 상 alert 보다 비모달 토스트(사용자 결정). switch 바깥이라 전환 중에도 유지 |
| A7 | 사용자 로그아웃과 구분 | `SessionNotices.expectUserSignOut()` 를 로그아웃 클로저가 서버 호출 **전에** 부른다. `followSessionStatuses` 는 `phase == .signedIn` 에서 처리하는 첫 `.expired`/`.signedOut` 이 이 표시를 **소비**하고, 표시가 있었으면 토스트를 내지 않는다 | 스트림 전달이 비동기라 "로그아웃 함수가 끝나면 표시 해제" 방식은 `.expired` 처리보다 해제가 먼저 일어날 수 있다. 소비 방식은 순서와 무관 |
| A8 | 탈퇴 중 만료 | 표시하지 않음(탈퇴는 `expectUserSignOut` 을 부르지 않는다) → 만료 토스트가 뜬다 | 이때 계정은 남아 있고 사용자는 다시 로그인해야 하므로 만료 안내가 사실과 맞다 |
| A9 | 큐 사용 여부 | `AppToastQueue` 대신 `SessionNotices.toast: AppToast?` 단일 값 | 세션 안내는 한 번에 하나. 여러 번 와도 최신 하나면 된다(중복 `.expired` 는 phase 가드로 이미 걸러진다) |

## 변경 계획

각 단계는 독립적으로 빌드가 통과해야 하고, 커밋 하나 분량이다.

### 1. Domain 창구와 채택 타입 — SDK 로컬 토큰 정리
- 파일:
  - `Modules/Core/Domain/Sources/SocialCredentialProviding.swift`
  - `App/Sources/SocialLogin/KakaoCredentialProvider.swift`, `NaverCredentialProvider.swift`, `AppleCredentialProvider.swift`, `SocialCredentialRouter.swift`
  - `App/Sources/DI/UITestSocialCredentialProvider.swift`
  - `Modules/Core/Domain/Testing/Sources/StubSocialCredentialProvider.swift`
  - `Modules/Features/My/Sources/MyWithdrawView.swift`, `Modules/Features/Login/Sources/LoginView.swift`(프리뷰 스텁)
  - `Modules/Features/Login/Tests/LoginViewModelTests.swift`(테스트 안 채택)
  - `App/Tests/KakaoCredentialProviderTests.swift`, `NaverCredentialProviderTests.swift`
- 변경:
  - 프로토콜에 `@MainActor func clearLocalTokens() async` 와 문서 주석("탈퇴 뒤 이 기기의 SDK 토큰을 지운다. 실패해도 알리지 않는다. 서버 연결 해제는 하지 않는다").
  - Kakao: `SDK` 에 `let logout: @MainActor (@escaping @Sendable () -> Void) -> Void` 추가. `.live` 는
    `UserApi.shared.logout { _ in done() }`(에러 무시 이유 주석: 로컬 토큰은 실패해도 지워지고, 탈퇴 뒤 서버 호출 실패는 예상된 일).
    어댑터는 `withCheckedContinuation` 으로 기다린다.
  - Naver: `SDK` 에 `let logout: @MainActor () -> Void`, `.live` 는 `NidOAuth.shared.logout()`.
  - Apple: 빈 구현 + 주석("클라이언트에 보관하는 토큰이 없다. 토큰 revoke 는 서버 책임").
  - Router: 보유한 모든 어댑터의 `clearLocalTokens()` 를 차례로 await.
  - 스텁·프리뷰·UI 테스트 대역: 빈 구현. `StubSocialCredentialProvider` 는 호출 기록이 필요하면 테스트 쪽 스파이로 해결(아래 2단계).
  - Kakao/Naver 테스트: `SDK(...)` 초기화에 새 필드 추가. 새 테스트 — `clearLocalTokens()` 가 SDK `logout` 을 한 번 부른다.
- 검증: `./.claude/scripts/xcbuild.sh build` 와 `test -only-testing:TravelPlannerTests/KakaoCredentialProviderTests`, `.../NaverCredentialProviderTests`(타깃 이름은 구현 중 확인).

### 2. 탈퇴 성공 뒤 정리 호출
- 파일: `Modules/Features/My/Sources/MyWithdrawViewModel.swift`, `Modules/Features/My/Tests/MyWithdrawViewModelTests.swift`
- 변경: `authRepository.withdraw` 가 성공한 뒤에만 `await credentialProvider.clearLocalTokens()`. 실패·취소 경로는 그대로.
  타입 문서 주석의 "성공하면 아무것도 하지 않는다"를 고친다.
- 테스트: 기록하는 스파이(`@MainActor final class SpySocialCredentialProvider` — 테스트 파일 안 또는 DomainTesting 에 추가, 구현 중 판단)로
  - 성공 → 정리 1회 (카카오·네이버·Apple·termsNotAgreed(nil) 모두)
  - `withdraw` 실패 → 정리 0회
  - 네이버 재로그인 취소/실패 → 정리 0회
- 검증: `test -only-testing:MyTests/MyWithdrawViewModelTests`(타깃 이름은 구현 중 확인).

### 3. 세션 안내 객체와 구독 분기
- 파일: 새 `App/Sources/Navigation/SessionNotices.swift`, `App/Sources/DI/AppContainer.swift`, `App/Sources/DI/AppContainer+My.swift`, `App/Tests/AppContainerSessionPhaseTests.swift`
- 변경:
  - `SessionNotices`: `var toast: AppToast?`, `private(set) var isUserSignOutExpected`, `func expectUserSignOut()`,
    `func handleSessionEnded(expired: Bool)`(표시를 소비하고, `expired && !표시` 일 때만 `toast = .info(...)`). 문구는 `String(localized:)` 로.
    계획 B 를 위한 자리라는 문서 주석.
  - `AppContainer` 가 `let sessionNotices = SessionNotices()` 소유.
  - `followSessionStatuses(_:session:notices:waitForSplash:)` — `.expired`/`.signedOut` 분기에서 `phase == .signedIn` 이면 `session.signOut()` 다음 `notices.handleSessionEnded(expired: status == .expired)`.
    `phase != .signedIn` 이면 지금처럼 무시(토스트 없음, 표시도 건드리지 않음). 문서 주석 갱신.
  - `makeMyView` 로그아웃 클로저: `sessionNotices.expectUserSignOut()` 후 `Self.signOut(authRepository)`.
- 테스트(`AppContainerSessionPhaseTests` 확장, 기존 호출부는 `notices:` 인자 추가):
  - 탭에서 `.expired` → `signOut` + 토스트 있음
  - 탭에서 `.signedOut` → `signOut` + 토스트 없음
  - `expectUserSignOut()` 뒤 `.expired` → `.signedOut` → `signOut` 1회, 토스트 없음, 표시 소비됨
  - 로그인 화면에서 `.expired` → 무시, 토스트 없음
  - 표시가 소비된 뒤 다시 로그인하고 `.expired` → 토스트 있음
- 검증: `test -only-testing:TravelPlannerTests/AppContainerSessionPhaseTests`.

### 4. 루트 표시 층과 문구
- 파일: `App/Sources/Navigation/RootView.swift`, `App/Resources/Localizable.xcstrings`
- 변경: `ZStack { switch }` 바깥, 기존 `.sheet`/`.fullScreenCover` 와 같은 층에 `.appToast(Bindable(container.sessionNotices).toast)`.
  카탈로그에 "로그인이 만료됐어요", "다시 로그인해 주세요" 키(영문 등 다른 언어가 카탈로그에 있으면 같이 채운다 — 구현 중 확인).
  주석: 표시 층을 switch 바깥에 두는 이유(phase 전환에 사라지지 않게), 계획 B 의 재동의 표시도 이 층에 붙는다는 것.
- 확인할 것(구현 중): 시트/풀스크린 커버가 떠 있는 상태에서 만료되면 `AppRouter.signOut()` 이 `presented = nil` 로 먼저 닫으므로 토스트가 가려지지 않는지.
  `AppToastView` 가 VoiceOver 안내를 하는지, 접근성 식별자가 있는지(UI 테스트에 필요).
- 검증: 빌드, 시뮬레이터에서 5단계 실행 인자로 육안 확인.

### 5. UI 테스트
- 파일: `App/Sources/DI/UITestLaunchArgument.swift`, `UITestAuthRepository.swift`, `UITestMemberRepository.swift`, `AppContainer.swift`(`makeUITestAuth`), `App/UITests/TravelPlannerSessionUITests.swift`
- 변경:
  - 인자 `-UITestSessionExpiresOnMy`: 스텁 회원 저장소의 `fetchMe` 가 스텁 인증의 `expire()`(새 메서드, `.expired` 방송 후 `.signedOut`) 를 부른다. 실제처럼 API 호출이 만료를 일으키게 하기 위함.
  - 인자 `-UITestSignOutAfterExpiry`: 스텁 `signOut()` 이 `.expired` 를 먼저 보낸 뒤 `.signedOut`(로그아웃 중 만료 재현).
  - 시나리오: (a) 로그인 → 마이 탭 → 로그인 화면 + 만료 토스트 보임. (b) 두 번째 인자로 로그인 → 마이 → 로그아웃 → 로그인 화면 + 토스트 없음.
- 검증: `test -only-testing:TravelPlannerUITests/TravelPlannerSessionUITests`, 마지막에 전체 `./.claude/scripts/xcbuild.sh test`.

## 테스트 전략

- 유닛
  - 어댑터: Kakao/Naver `clearLocalTokens()` → SDK `logout` 1회(주입 `SDK`). Apple 은 호출만 되면 된다(테스트 생략 가능).
  - Router: 등록된 어댑터 모두에 정리 전달(스파이 어댑터 2개) — `App/Tests` 에 새 테스트 또는 `AppContainerSocialLoginTests` 확장(구현 중 판단).
  - `MyWithdrawViewModelTests`: 성공 시만 정리, 실패·취소 시 미호출.
  - `AppContainerSessionPhaseTests`: 3단계의 5개 분기.
- UI: 5단계의 두 시나리오. 네트워크 없이 스텁으로.
- 고칠 기존 테스트: `AppContainerSessionPhaseTests`(시그니처), Kakao/Naver 어댑터 테스트(`SDK` 초기화), `LoginViewModelTests`(채택 타입).

## 위험 요소

| 위험 | 가능성 | 대응 |
|---|---|---|
| 카카오 `logout` completion 이 오지 않아 정리가 끝나지 않음 | 낮음 | 탈퇴 화면은 비구조 Task 라 화면 전환을 막지 않는다. 그래도 걸리면 어댑터에서 대기 없이 호출만 하도록 바꾼다(구현 중 판단, 문서에 기록) |
| 로그아웃 표시(A7)가 소비되지 않고 남아 다음 만료 안내를 삼킴 | 낮음 | 로그아웃은 반드시 `.signedOut` 을 방송한다(`AuthSession.signOut`). 탭 상태에서 처리되는 첫 이벤트가 소비. 3단계 마지막 테스트가 고정 |
| 스플래시 직후(복원 세션) 첫 API 에서 만료 → 탭이 잠깐 보였다 로그인으로 | 중간 | 기존 동작. 이번엔 토스트가 이유를 설명한다. 스플래시에서 미리 검증하는 것은 범위 밖 |
| SDK 콜백 Swift 6 동시성 경고 | 중간 | 기존 어댑터처럼 `@MainActor` 클로저 + `@Sendable` 전달. 억제 금지 |
| 토스트가 시트 아래에 깔림 | 낮음 | `signOut()` 이 모달을 먼저 비운다. 4단계에서 확인 |
| 프로토콜 변경으로 데모 앱 빌드 실패 | 낮음 | 데모는 `StubSocialCredentialProvider` 를 쓴다(1단계에서 함께 고침). 빌드로 확인 |

## 롤백

단계별 커밋이라 되돌릴 커밋만 `git revert` 한다.
- 1·2단계 되돌리면 탈퇴 후 SDK 토큰이 남는 이전 동작(D7).
- 3·4·5단계 되돌리면 만료 시 문구 없이 화면만 전환하는 이전 동작.
서버·저장 데이터 변경이 없어 마이그레이션은 없다.
