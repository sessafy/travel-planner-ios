# 소셜 로그인 연결 (카카오·네이버·Apple → 서버 로그인 → 약관·가입 → 세션 복원·만료)

브랜치: `develop` 에서 `feature/social-login` 을 따고 `develop` 으로 PR 한다.

## 목표

- 로그인 화면의 세 버튼이 각 소셜 SDK 로 토큰을 받아 `POST /auth/login` 을 부른다.
  - 결과 `.completed` → 탭 화면.
  - `.signupRequired(token)` → 서버 약관(`GET /terms`)을 그린 약관 화면 → 동의 → `POST /auth/signup` → 탭 화면.
  - `.termsAgreementRequired` → 같은 약관 화면(재동의 모드) → `POST /terms/agreements` → 탭 화면.
  - `AuthError.withdrawnMember` → 기존 탈퇴 계정 시트(`LoginRoute.withdrawnAccount`).
  - 사용자가 소셜 로그인을 취소하면 아무 안내 없이 로그인 화면에 머문다. 그 밖의 실패는 다시 시도 안내.
- 로그인 중에는 버튼이 잠기고 진행 표시가 보인다(연타로 요청이 두 번 나가지 않는다).
- 앱을 다시 켜면 Keychain 에 세션이 있을 때 스플래시 뒤 바로 탭 화면이 보인다.
- 토큰 재발급이 실패해 세션이 `.expired` 가 되면 로그인 화면으로 돌아간다.
- 마이의 "로그아웃"이 `AuthRepository.signOut()` 을 불러 Keychain 토큰을 지운다(지우지 않으면 재시작 때 복원돼 버린다).
- 카카오·네이버 키가 비어 있어도 빌드·실행된다. 그 버튼만 "설정되지 않음" 실패로 처리된다.
- `./.claude/scripts/xcbuild.sh test` 통과, UI 테스트는 스텁 인증으로 통과.

## 범위 밖

- 회원 탈퇴 서버 호출(`withdraw(naverAccessToken:)`). 탈퇴 화면은 샘플 그대로 두되, 아래 결정 D8 대로 로컬 토큰만 지운다.
- 약관 "보기"(contentURL 열기), 로그인 화면 하단 약관 링크.
- 세션 만료 안내 토스트/알림 문구(화면 전환만 한다).
- ATS 예외 제거·HTTPS 전환.
- 저장된 세션으로 복원했는데 약관 재동의가 남아 있는 경우의 처리(위험 요소 참고).

## 전제

### 이미 있는 것 (소비만 한다)

- 서버 로그인·가입·약관: `Modules/Core/Data/Sources/RemoteAuthRepository.swift:35`(`signIn`), `:81`(`signUp`), `RemoteTermsRepository`.
  `AppContainer.authRepository` / `termsRepository` 로 이미 조립돼 있다(`App/Sources/DI/AppContainer.swift:90-92`).
- 토큰 저장·재발급: `Modules/Core/Auth/Sources/AuthSession.swift`(actor, Keychain `KeychainTokenStore`, 동시 재발급을 한 Task 로 합침)
  와 `Modules/Core/Networking/Sources/Middleware/AuthMiddleware.swift`(Bearer 부착, 401 시 한 번 재발급 후 재시도).
  **플랫폼 조사가 권한 "actor 로 재발급 중복 방지"는 이미 구현돼 있다. 새로 만들지 않는다.**
- 세션 상태 스트림: `AuthRepository.sessionStatuses()` — 첫 값이 현재 상태(Keychain 에 토큰 있으면 `.signedIn`),
  재발급 실패 시 `.expired` 다음 `.signedOut`. 구독마다 새 스트림.
- 도메인 타입: `SocialCredential`(`.kakao(accessToken:)`, `.naver(accessToken:)`, `.apple(identityToken:authorizationCode:)`),
  `SocialProvider`, `SignInResult`, `AuthError`, `SignupToken`(`init(_:)`, `rawValue`), `Terms`, `TermsAgreement`, `TermsRepository`, `TermsError`.
- 테스트 더블: `Modules/Core/Domain/Testing/Sources/StubAuthRepository.swift`, `StubTermsRepository.swift`, `Terms+Fixtures.swift`.

### 변경 지점

- `App/Sources/DI/AppContainer+Login.swift:24` `makeLoginView` — 지금은 어느 버튼이든 `.termsAgreement` push, DEBUG 인자 분기 포함.
- `App/Sources/DI/AppContainer+Login.swift:48` `makeView(for: LoginRoute)` — 약관이 `.sample`, `onAgree` 가 `completeSignIn()`.
- `Modules/Features/Login/Sources/LoginView.swift:15` `LoginView(onSelect:)` — 로딩·에러 상태 없음.
- `Modules/Features/Login/Sources/TermsAgreementView.swift:15` `TermsAgreementView(state:onAgree:)` — 동의 결과를 내보내지 않음.
- `Modules/Features/Login/Interface/Sources/LoginRoute.swift:12` — `.termsAgreement` 에 연관값 없음.
- `Modules/Features/Login/Project.swift` — Domain 의존 없음. 규칙상 `(.feature, .domain)`, `(.featureInterface, .domain)` 허용(`Tuist/ProjectDescriptionHelpers/Module.swift:215`).
- `App/Sources/Navigation/RootView.swift` `splash` — 1초 sleep 후 `finishSplash()`. `App/Sources/Navigation/AppRouter.swift` `finishSplash/completeSignIn/signOut`, `SessionControlling.swift`.
- `App/Sources/AppDelegate.swift:24` `initialPhase(arguments:)`, `App/Sources/DI/UITestLaunchArgument.swift`.
- `App/Sources/DI/AppContainer+My.swift:15` 로그아웃, `:30` 탈퇴 — 지금 `session.signOut()` 만 부름.
- `App/Sources/TravelPlannerApp.swift` `.onOpenURL { appDelegate.router.handle($0) }` — 소셜 콜백 URL 을 먼저 걸러야 한다.
- `App/Project.swift` — `additionalInfoPlist`, `entitlements`, `dependencies`.
- `Tuist/Package.swift` — 외부 패키지.
- `Tuist/ProjectDescriptionHelpers/AppConstants.swift:29`(`urlScheme`), `:36`(`clientKeys`), `Settings+Common.swift:88-97`(clientKeys → Info.plist, `CFBundleURLTypes` 생성).
- `Configurations/ClientKeys.xcconfig.example` — 키 템플릿. 실제 `ClientKeys.xcconfig` 는 gitignore, `#include?` 라 없어도 빌드됨.

### API (플랫폼 조사, 공식 문서 확인분)

| 심볼 | 도입 | 비고 |
|---|---|---|
| `ASAuthorizationAppleIDProvider().createRequest()`, `ASAuthorizationController` + delegate/presentationContextProvider | iOS 13 | 폴백 불필요(최소 17.0) |
| `ASAuthorizationAppleIDCredential.identityToken: Data?`, `.authorizationCode: Data?` | iOS 13 | UTF-8 문자열로 변환해 보낸다 |
| 엔타이틀먼트 `com.apple.developer.applesignin` = `["Default"]` | iOS 13 | App ID 에 Sign in with Apple 기능 필요 |
| 카카오 `KakaoSDK.initSDK(appKey:)`, `UserApi.isKakaoTalkLoginAvailable()`, `UserApi.shared.loginWithKakaoTalk` / `loginWithKakaoAccount`, `AuthApi.isKakaoTalkLoginUrl(_:)`, `AuthController.handleOpenUrl(url:)` | SDK iOS 15+ | SPM `https://github.com/kakao/kakao-ios-sdk` (조사 시점 최신 2.30.0) |
| 네이버 `NidOAuth.shared.initialize(...)`, `requestLogin(...)`, `handleURL(_:) -> Bool`, `accessToken` | SDK 5.x iOS 15+ | SPM `https://github.com/naver/naveridlogin-sdk-ios-swift` (5.2.1), 제품 `NidThirdPartyLogin` |

- 두 SDK 모두 completion 기반 → `withCheckedThrowingContinuation` 으로 감싸고 `@MainActor` 에서 호출한다.
- SDK 의 `.shared` 는 SDK 가 제공하는 것이라 "싱글턴 새로 만들지 않기" 규칙 위반이 아니다. 단 앱 코드는 프로토콜 뒤에서만 쓴다.
- **구현 중 확인**: 네이버 `initialize` 파라미터 정확한 이름(clientId/clientSecret/appName/urlScheme), 카카오 `OAuthToken.accessToken` 필드명,
  `LSApplicationQueriesSchemes` 값(카카오 `kakaokompassauth`, `kakaolink` / 네이버 `naversearchapp`, `naversearchthirdlogin` 로 알려짐), 두 SDK 의 Tuist `productTypes`(정적/동적) 필요 여부.

### 콘솔·키 (사용자가 정한 값)

**콘솔 번들 ID 등록과 실제 키 값 입력은 사용자가 나중에 한다. 구현은 키가 비어 있는 상태에서 빌드·테스트가 통과하는 것까지다.**
SDK 실제 로그인 수동 검증(4~6단계의 "수동" 항목)은 키가 들어온 뒤로 미루고, 완료 보고에 미검증으로 남긴다.

- 카카오: 카카오 로그인 사용 설정 ON, 동의항목 없음, iOS 플랫폼 번들 ID 등록, 네이티브 앱 키 → `KAKAO_NATIVE_APP_KEY`(빈칸으로 두고 사용자가 채운다).
- 네이버: URL Scheme **`travelplannernaverlogin`**. Client ID/Secret → `NAVER_CLIENT_ID`, `NAVER_CLIENT_SECRET`(빈칸).
- Debug 번들 ID 는 `.dev` 접미사가 붙는다(`Configurations/Debug.xcconfig` `BUNDLE_ID_SUFFIX`). **카카오·네이버 콘솔에 두 번들 ID 를 모두 등록해야 한다.**

### 알려진 함정

- 기존 딥링크 스킴 `travelplanner` 와 `onOpenURL` 이 한 곳이다. 카카오(`AuthApi.isKakaoTalkLoginUrl`)·네이버(`handleURL` 가 true)를 먼저 처리하고 나머지만 라우터로.
- Apple 로그인은 시뮬레이터에 Apple ID 로그인이 돼 있어야 동작한다. UI 테스트는 스텁으로 돈다.
- 가이드라인 5.1.1(v): 소셜 SDK 토큰은 저장하지 않는다. 우리 토큰만 Keychain(이미 `AuthSession`).
- `.termsAgreementRequired` 인 경우 `RemoteAuthRepository` 가 이미 세션을 시작했다(`sessionStatuses` 에 `.signedIn` 이 온다). 그래서 phase 전환을 `.signedIn` 상태에 자동으로 묶으면 약관 재동의를 건너뛴다.

## 결정 사항

| # | 결정 | 선택 | 이유 |
|---|---|---|---|
| D1 | 소셜 SDK 범위 | 카카오·네이버·Apple 3종 모두 이번에 (사용자 선택) | 서버 명세가 "SDK 가 준 토큰"을 요구, 앱 간 간편 로그인 지원 |
| D2 | 로직 위치 | Login 모듈에 `@MainActor @Observable` ViewModel (사용자 선택). Login 이 Domain 에 의존 | 단위 테스트 가능. 앱은 MVVM 으로 가기로 했고 **이 작업이 첫 Feature ViewModel** 이다(사용자 확인). 이후 Feature 가 따를 기준이 되므로 모양을 단순하게 유지한다. 화면 이동(push/present/세션 전환)은 클로저로 App 에 맡겨 기존 경계(Feature 는 `SessionControlling` 을 모름)를 지킨다 |
| D3 | 소셜 토큰 획득 추상화 | Domain 에 `SocialCredentialProviding` 프로토콜 + `SocialLoginError`, SDK 어댑터는 App(`App/Sources/SocialLogin/`) | Firebase 와 같은 원칙("모듈은 외부 SDK 를 모른다", `App/Project.swift` 주석). Feature 가 SDK 를 import 하지 않음 |
| D4 | 약관 화면 진입 데이터 | `LoginRoute.termsAgreement(TermsAgreementPurpose)`, Purpose 는 LoginInterface 에 `.signUp(signupToken: String)` / `.reagreement` | Route 는 Hashable 값이어야 해서 ViewModel 인스턴스를 넘길 수 없다. Interface 를 Domain 에 묶지 않으려 원시 문자열로 두고 Login 이 `SignupToken` 으로 감싼다 |
| D5 | 약관 화면 입력 | 서버 `fetchTerms()` 결과를 `TermsAgreementItem`(id = `String(termsID)`) 으로 매핑. 동의 결과는 모든 약관에 대한 `[TermsAgreement]` | `signUp`/`agree` 가 모든 약관(선택 포함) 동의 여부를 요구 |
| D6 | phase 와 세션 상태 연결 | App 에 `static func followSessionStatuses(statuses:session:)` (기존 `clearItemCacheWhenSignedOut` 과 같은 모양). 첫 상태로 스플래시 종료 방향 결정, 이후 `.expired`/`.signedOut` 만 `session.signOut()`. 이후 `.signedIn` 은 무시하고 로그인 완료는 ViewModel 결과로만 `completeSignIn()` | 함정 마지막 항목. 기존 패턴 재사용, 테스트 가능 |
| D7 | 스플래시 | 최소 표시 시간(1초)과 첫 세션 상태를 모두 기다린 뒤 `finishSplash(isSignedIn:)` | 기존 `RootView.splash` 의 sleep 을 유지하며 복원 추가 |
| D8 | 로그아웃·탈퇴 | 로그아웃은 `authRepository.signOut()` 을 부르고 화면 전환은 D6 이 한다. 탈퇴 화면(샘플)도 당장은 `signOut()` 으로 로컬 토큰을 지운다 | 세션 복원을 넣으면 토큰을 안 지울 때 재시작 시 다시 로그인돼 버린다. 실제 탈퇴 호출은 범위 밖 |
| D9 | 재동의 화면에서 뒤로 가기 | `authRepository.signOut()` 호출 | `.termsAgreementRequired` 에서 이미 세션이 생겨 있어 그대로 두면 재시작 때 복원된다 |
| D10 | 키 관리 | `KAKAO_NATIVE_APP_KEY`, `NAVER_CLIENT_ID`, `NAVER_CLIENT_SECRET` 를 `AppConstants.clientKeys`·`ClientKeys.xcconfig.example` 에 추가, 값은 빈칸. `AppConfiguration` 에 옵셔널로 읽음(빈 문자열 → nil) | 기존 방식. **충돌**: 템플릿은 "서버 시크릿은 항목조차 만들지 않는다"고 하지만 네이버 SDK 는 앱에 Client Secret 을 요구한다. 네이버 공식 iOS SDK 설계상 불가피하다고 템플릿 주석에 예외로 기록한다 |
| D11 | UI 테스트 | App 에 DEBUG 전용 `UITestAuthRepository`·`UITestTermsRepository`·`UITestSocialCredentialProvider`(기존 `UITestItemRepository` 패턴). 인자로 로그인 결과 선택 | App 은 `*Testing` 에 의존 불가(`validateAppDependencies`) |

## 변경 계획

각 단계는 독립적으로 빌드·테스트가 통과하고 커밋 하나 분량이다.

### 1. Domain: 소셜 자격 증명 제공 프로토콜

- 파일: `Modules/Core/Domain/Sources/SocialCredentialProviding.swift`, `SocialLoginError.swift`,
  `Modules/Core/Domain/Testing/Sources/StubSocialCredentialProvider.swift`
- 변경:
  - `public protocol SocialCredentialProviding: Sendable { @MainActor func credential(for provider: SocialProvider) async throws(SocialLoginError) -> SocialCredential }`
  - `public enum SocialLoginError: Error, Equatable, Sendable { case cancelled, notConfigured, failed }`
  - 스텁은 provider 별 `Result` 를 받는다.
- 검증: 빌드. (순수 선언이라 테스트 없음)

### 2. Login: 로그인 ViewModel 과 화면 연결

- 파일: `Modules/Features/Login/Project.swift`(dependencies·testDependencies·demoDependencies 에 `.module(.domain)`, 테스트·데모에 `.testing(.domain)`),
  `Modules/Features/Login/Sources/LoginViewModel.swift`(신규), `LoginOption.swift`(`var provider: SocialProvider`),
  `LoginView.swift`, `Modules/Features/Login/Demo/Sources/LoginDemoApp.swift`, `Localizable`(Login 리소스)
- 변경:
  - `@MainActor @Observable final class LoginViewModel` — 생성자 주입: `any AuthRepository`, `any SocialCredentialProviding`,
    클로저 `onSignedIn: () -> Void`, `onTermsRequired: (TermsAgreementPurpose) -> Void`, `onWithdrawnMember: () -> Void`.
  - 상태: `private(set) var signingInOption: LoginOption?`(nil 이 아니면 버튼 잠금·해당 버튼에 진행 표시), `var failure: LoginFailure?`(알림용).
  - `func signIn(with option:) async`: 진행 중이면 무시 → credential → `signIn` → 결과 분기.
    `SocialLoginError.cancelled` 는 조용히 종료, `.notConfigured`/`.failed`/`AuthError.socialAuthenticationFailed`/`.unavailable` 는 `failure` 설정, `.withdrawnMember` 는 `onWithdrawnMember`.
  - `LoginView(viewModel:)` 로 바꾸고 `.alert` 로 `failure` 표시. 기존 `LoginView(onSelect:)` 는 제거(사용처: App, 데모, 프리뷰).
  - 이 단계에서 App 은 컴파일을 위해 임시로 `StubSocialCredentialProvider` 를 쓸 수 없으므로(App→Testing 금지),
    `App/Sources/SocialLogin/UnconfiguredSocialCredentialProvider.swift`(모든 provider `.notConfigured`) 를 넣어 조립한다.
    결과 `.signupRequired/.termsAgreementRequired` 는 이 단계에선 기존 `.termsAgreement` push 로 연결(3단계에서 교체).
- 검증: `LoginViewModelTests` 통과, 앱 빌드, 데모 앱 빌드.

### 3. Login: 서버 약관 화면과 가입·재동의

- 파일: `Modules/Features/Login/Interface/Sources/LoginRoute.swift`, `TermsAgreementPurpose.swift`(신규, Interface),
  `Modules/Features/Login/Sources/TermsAgreementViewModel.swift`(신규), `TermsAgreementView.swift`, `TermsAgreementViewState.swift`,
  `TermsAgreementViewState+Sample.swift`, `Terms+TermsAgreementItem.swift`(신규 매핑), `App/Sources/DI/AppContainer+Login.swift`,
  `App/Tests/AppRouteTests.swift`(LoginRoute case 변경 반영)
- 변경:
  - `LoginRoute.termsAgreement(TermsAgreementPurpose)`.
  - `TermsAgreementViewModel`: 주입 `AuthRepository`, `TermsRepository`, purpose, 클로저 `onCompleted`, `onRestartSignIn`(가입 토큰 만료·이미 가입됨 → 로그인 화면으로 pop).
    상태 `phase: loading | loaded(TermsAgreementSelection) | failed`, `isSubmitting`, `failure`.
    `load()` → `fetchTerms()`; `submit()` → `.signUp`: `signUp(with:agreements:)`, `.reagreement`: `agree(_:)`.
    에러: `signupTokenExpired`/`alreadySignedUp` → 안내 후 `onRestartSignIn`; `requiredTermsNotAgreed`/`unavailable` → 다시 시도 안내.
    재동의 모드에서 화면을 떠나면(D9) `authRepository.signOut()`.
  - `TermsAgreementView(viewModel:)`: 로딩/실패(다시 시도) 상태 추가, 체크 상태는 ViewModel 의 `TermsAgreementSelection` 으로 이동.
  - `TermsAgreementSelection` 은 그대로 두고 `agreements(termsIDs:) -> [TermsAgreement]` 같은 변환은 ViewModel/매핑 쪽에 둔다.
  - App: `makeView(for: .termsAgreement(purpose))` 에서 ViewModel 생성, `onCompleted = session.completeSignIn`, `onRestartSignIn = router.popToRoot`(라우터 API 이름은 구현 중 확인).
- 검증: `TermsAgreementViewModelTests` 통과, 기존 `TermsAgreementSelectionTests` 통과, 앱 빌드.

### 4. App: Apple 로그인 어댑터와 조립

- 파일: `App/Sources/SocialLogin/AppleCredentialProvider.swift`, `App/Sources/SocialLogin/SocialCredentialRouter.swift`
  (provider 별 어댑터로 위임하는 `SocialCredentialProviding` 구현), `App/Project.swift`(entitlement), `App/Sources/DI/AppContainer.swift`, `AppContainer+Login.swift`
- 변경:
  - `@MainActor final class AppleCredentialProvider: NSObject, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding`,
    continuation 으로 감싼다. `ASAuthorizationError.canceled` → `.cancelled`, 토큰/코드 nil 이나 UTF-8 실패 → `.failed`.
    presentation anchor 는 연결된 `UIWindowScene` 의 key window(없으면 `preconditionFailure` 대신 `.failed`).
  - 엔타이틀먼트 `"com.apple.developer.applesignin": ["Default"]` 추가.
  - `AppContainer` 에 `socialCredentialProvider: any SocialCredentialProviding` 추가. 카카오·네이버는 아직 `.notConfigured`.
- 검증: 앱 빌드, 시뮬레이터(Apple ID 로그인 상태)에서 Apple 버튼 → 서버 응답에 따라 약관 또는 탭. 수동.

### 5. App: 카카오 SDK

- 파일: `Tuist/Package.swift`, `App/Project.swift`(external `KakaoSDKAuth`, `KakaoSDKUser` 등, Info.plist), `Tuist/ProjectDescriptionHelpers/AppConstants.swift`(clientKeys),
  `Settings+Common.swift`(URL 스킴 추가 경로), `Configurations/ClientKeys.xcconfig.example`, `App/Sources/DI/AppConfiguration.swift`,
  `App/Sources/SocialLogin/KakaoCredentialProvider.swift`, `App/Sources/TravelPlannerApp.swift`
- 변경:
  - 키 `KAKAO_NATIVE_APP_KEY` 추가(빈칸). Info.plist `CFBundleURLTypes` 에 `kakao$(KAKAO_NATIVE_APP_KEY)`, `LSApplicationQueriesSchemes` 추가.
  - `AppConfiguration.kakaoNativeAppKey: String?`(빈 값 → nil). 값이 있을 때만 앱 시작 시 `KakaoSDK.initSDK`. 없으면 provider 가 `.notConfigured`.
  - 카카오톡 설치 여부로 `loginWithKakaoTalk` / `loginWithKakaoAccount` 분기, 취소 에러 → `.cancelled`.
  - `onOpenURL`: 카카오 로그인 URL 이면 `AuthController.handleOpenUrl` 후 종료, 아니면 기존 라우터. 이 판정을 `SocialLoginURLHandling` 으로 묶어 6단계에서 네이버를 더한다.
- 검증: `tuist install && tuist generate` 후 빌드. 키를 넣은 로컬에서 수동 로그인. 키 없이도 빌드·실행 확인.

### 6. App: 네이버 SDK

- 파일: 5단계와 같은 축 + `App/Sources/SocialLogin/NaverCredentialProvider.swift`
- 변경:
  - 키 `NAVER_CLIENT_ID`, `NAVER_CLIENT_SECRET`(빈칸, D10 주석). URL 스킴 `travelplannernaverlogin` 은 비밀이 아니므로 `AppConstants` 상수로 두고 URL Types 에 추가.
  - `NidOAuth.shared.initialize(...)`(파라미터는 구현 중 확인), `requestLogin` 을 continuation 으로 감싸 access token 반환.
  - `onOpenURL` 처리에 `NidOAuth.shared.handleURL(_:)` 추가.
- 검증: 빌드, 키를 넣은 로컬에서 수동 로그인(네이버 콘솔 멤버 관리에 테스트 계정 등록 필요).

### 7. App: 세션 복원·만료·로그아웃

- 파일: `App/Sources/DI/AppContainer.swift`(D6 함수), `App/Sources/Navigation/SessionControlling.swift`, `AppRouter.swift`, `RootView.swift`,
  `App/Sources/DI/AppContainer+My.swift`, `App/Sources/AppDelegate.swift`
- 변경:
  - `SessionControlling.finishSplash()` → `finishSplash(isSignedIn: Bool)`(스플래시 단계가 아니면 무시 유지).
  - `static func followSessionStatuses(_ statuses: AsyncStream<SessionStatus>, session: any SessionControlling) async`:
    첫 값은 스플래시 종료 방향으로 넘기고(스플래시 최소 시간은 RootView 가 기다림), 이후 `.expired`/`.signedOut` 이면 phase 가 `.signedIn` 일 때만 `session.signOut()`.
    RootView 의 splash `.task` 에서 최소 시간과 첫 상태를 함께 기다리도록 정리(정확한 소유 위치는 구현 중 확인 — 컨테이너가 앱 수명 Task 로 시작하는 기존 `startClearingItemCache` 방식 우선).
  - 마이 로그아웃·탈퇴: `Task { try? await authRepository.signOut() }` 가 아니라 에러를 주석과 함께 처리(signOut 은 실패해도 로컬 토큰을 지우고 `.signedOut` 을 보낸다 — `RemoteAuthRepository.swift` 주석 D9). 화면 전환은 상태 구독이 한다.
- 검증: `AppContainerSessionPhaseTests`(신규), `AppRouterSessionTests` 갱신 통과. 수동: 로그인 → 앱 종료 → 재실행 시 탭, 로그아웃 → 재실행 시 로그인.

### 8. UI 테스트 전환

- 파일: `App/Sources/DI/UITestLaunchArgument.swift`, `UITestAuthRepository.swift`·`UITestTermsRepository.swift`·`UITestSocialCredentialProvider.swift`(신규, DEBUG),
  `AppContainer.swift`(인자에 따라 선택, `makeItemRepository` 와 같은 모양), `AppDelegate.swift`, `App/UITests/TravelPlannerSessionUITests.swift`, `App/Tests/AppDelegateLaunchPhaseTests.swift`
- 변경:
  - `skipOnboarding` 은 "스텁 인증 + 로그인 결과 completed" 로 의미를 바꾸고, `sampleWithdrawnAccount` 는 "스텁 결과 withdrawnMember" 로, 새 인자 `-UITestSignupRequired` 로 약관 흐름 테스트.
  - 스텁 인증일 때 세션 상태 첫 값은 항상 `.signedOut`(UI 테스트가 이전 실행의 Keychain 에 영향받지 않게).
  - `makeLoginView` 안의 DEBUG 분기는 제거(저장소 선택으로 대체).
- 검증: `./.claude/scripts/xcbuild.sh test` 전체 통과.

## 테스트 전략

새 테스트는 Swift Testing, 이름은 `동작_조건_기대결과`.

- `Modules/Features/Login/Tests/LoginViewModelTests.swift`
  - completed → `onSignedIn` 한 번
  - signupRequired(token) → `onTermsRequired(.signUp(signupToken: token.rawValue))`
  - termsAgreementRequired → `onTermsRequired(.reagreement)`
  - `AuthError.withdrawnMember` → `onWithdrawnMember`
  - `SocialLoginError.cancelled` → `failure == nil`, 콜백 없음
  - `.notConfigured`, `AuthError.unavailable` → `failure` 설정
  - 진행 중 두 번째 호출 무시(스텁에 대기 지점 — sleep 금지, continuation 으로 동기화)
- `Modules/Features/Login/Tests/TermsAgreementViewModelTests.swift`
  - load 성공 → 항목 매핑(필수/선택, contentURL nil → hasDetail false)
  - load 실패 → `.failed`, 다시 시도 시 재요청
  - signUp 모드 submit → `signUp` 에 모든 약관 동의 여부 전달(선택 해제 항목은 agreed false), 성공 시 `onCompleted`
  - reagreement 모드 submit → `agree` 호출
  - `signupTokenExpired`/`alreadySignedUp` → `onRestartSignIn`
  - 스텁이 호출 인자를 기록해야 하므로 `StubAuthRepository`/`StubTermsRepository` 에 기록 기능이 없으면 Login 테스트 안의 Spy 로 만든다(구현 중 확인).
- `App/Tests/AppContainerSessionPhaseTests.swift`
  - 첫 `.signedIn` → `finishSplash(isSignedIn: true)`, 첫 `.signedOut` → false
  - 이후 `.expired` → `signOut()`, 이후 `.signedIn` → 아무 일 없음
- 수정: `AppRouterSessionTests`(finishSplash 시그니처), `AppDelegateLaunchPhaseTests`, `AppRouteTests`(LoginRoute), `TravelPlannerSessionUITests`, `LoginOptionTests`(provider 매핑 추가).

## 위험 요소

| 위험 | 가능성 | 대응 |
|---|---|---|
| 카카오·네이버 바이너리 SDK 가 Tuist 정적 링크·Swift 6 strict concurrency 와 충돌 | 중 | 5·6단계를 따로 커밋. `productTypes` 조정, SDK 호출은 `@MainActor` 어댑터 안에 가둠. 경고는 `@preconcurrency import` 로 한정하고 이유 주석 |
| 네이버 SDK 파라미터·Info.plist 키를 문서로 확인 못 함 | 중 | 구현 중 SDK 소스(`NidOAuth.swift`)·README 로 확인 |
| 복원 세션이 약관 재동의 대기 상태(앱 강제 종료) | 낮 | D9 로 대부분 막힘. 남는 경우 API 가 `TERMS_NOT_AGREED` → 이번 범위 밖, 후속 작업 |
| `finishSplash` 시그니처 변경으로 라우터 테스트 다수 수정 | 중 | 7단계에서 함께 수정 |
| 서버가 다른 카카오/네이버 앱으로 토큰을 검증 → `SOCIAL_AUTH_FAILED` | 중 | 수동 검증 때 서버 담당자와 앱 일치 확인 |
| Debug 번들 ID(`.dev`) 미등록으로 SDK 로그인 실패 | 중 | 콘솔에 두 번들 ID 등록(전제에 기록) |
| 네이버 Client Secret 이 앱 번들에 평문 | 확정 | 네이버 SDK 설계상 불가피. 템플릿에 예외 주석(D10) |

## 롤백

- 단계별 커밋이므로 `git revert` 로 역순 되돌린다.
- 5·6단계(SDK)만 되돌려도 1~4·7·8 은 동작한다(카카오·네이버 버튼은 `.notConfigured`).
- 7단계를 되돌리면 복원·만료가 빠지고 기존 1초 스플래시 → 로그인 흐름으로 돌아간다.
