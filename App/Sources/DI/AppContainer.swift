//
//  AppContainer.swift
//  TravelPlanner
//

import Auth
import Data
import Diagnostics
import Domain
import FeatureFlags
import Foundation
import Networking
import os
import Tracking
import Trip

/// 앱의 조립 지점(composition root).
///
/// 구현 타입(`APIClientFactory`, `AuthSession`, `KeychainTokenStore`, `RemoteAuthRepository`, `RemoteMemberRepository`,
/// `RemoteTermsRepository`, `RemoteTripRepository`, `RemoteAppConfigRepository`, `DiagnosticReporter`, `CrashlyticsDiagnosticSink`,
/// `LoggerDiagnosticSink`, `NetworkBreadcrumbAdapter`, `FirebaseEventTracker`, `LoggerEventTracker`,
/// `RemoteConfigFeatureFlagProvider`, `DefaultFeatureFlagProvider`)을
/// 아는 곳은 여기뿐이다.
/// 피처는 Domain 프로토콜만 받는다. 피처별 화면 생성은 `AppContainer+<Feature>.swift` 에 둔다.
@MainActor
final class AppContainer {
    /// 로그인·로그아웃과 세션 상태. 인증 미들웨어와 같은 `AuthSession` 을 쓴다.
    let authRepository: any AuthRepository
    /// 심사용 로그인. `authRepository` 와 같은 인스턴스라 세션 상태가 `sessionStatuses()` 로 간다.
    let reviewAuthRepository: any ReviewAuthRepository
    /// 내 정보 조회, 프로필 변경. 세션은 `authRepository` 가 맡는다.
    /// 화면용(재동의 신호)과 탈퇴용(신호 없음) 저장소, 재동의 신호 스트림을 함께 든다(`MemberRepositories`).
    let memberRepositories: MemberRepositories
    /// 약관 목록과 동의. 목록은 로그인 전에도 부를 수 있다.
    let termsRepository: any TermsRepository
    /// 여행 목록·상세·만들기·수정·삭제·나가기와 지역. 변경 알림을 앱 전체가 공유하도록 하나만 만든다.
    let tripRepository: any TripRepository
    /// 초대 미리보기·참여. `tripRepository` 와 같은 인스턴스라 참여 알림이 `tripChanges()` 로 간다.
    let invitationRepository: any InvitationRepository
    /// 장소 후보·반응. `tripRepository` 와 같은 인스턴스라 후보 변경 알림이 `tripChanges()` 로 간다.
    let candidateRepository: any CandidateRepository
    /// 일정·확정. `tripRepository` 와 같은 인스턴스라 일정·확정 변경 알림이 `tripChanges()` 로 간다.
    let scheduleRepository: any ScheduleRepository
    /// 소셜 SDK 로 서버에 보낼 자격 증명을 받는다. 앱 키가 비어 있는 제공자는 `.notConfigured` 다.
    let socialCredentialProvider: any SocialCredentialProviding
    /// 소셜 SDK 의 콜백 URL 처리. 초기화한 SDK 만 들어 있다. 딥링크보다 먼저 묻는다.
    let socialLoginURLHandlers: [any SocialLoginURLHandling]
    /// 여행 초대·확정 일정의 카카오톡 공유. 카카오 SDK 를 초기화하지 않았으면 항상 실패하는 대체물이다.
    let kakaoSharer: any TripKakaoSharing
    /// 피처에 넘길 이벤트 기록기. 앱 전체에서 하나를 쓴다.
    let eventTracker: any EventTracking
    /// 피처에 넘길 플래그 제공자. 앱 전체에서 하나를 쓴다.
    let featureFlags: any FeatureFlagProviding
    /// 앱을 켤 때 로그인 전에 한 번 받는 앱 설정. `AppRootView` 가 받기 시작하고 강제 업데이트를 판단한다.
    let appConfigStore: AppConfigStore
    /// 세션 상태에서 나오는 안내(만료 토스트). 세션 상태 구독이 채우고 `RootView` 가 보여 준다.
    let sessionNotices = SessionNotices()

    /// 앱 수명 동안 하나만 둔다. 설정(타임아웃 등)은 `APIClientFactory.makeSession()` 이 정한다.
    private let session: URLSession

    init(configuration: AppConfiguration) {
        // 이 컨테이너는 didFinishLaunching 보다 먼저 만들어진다. 싱크를 고르기 전에 초기화해야 한다.
        let firebaseDecision = FirebaseBootstrap.configureIfAvailable()

        guard let bundleIdentifier = Bundle.main.bundleIdentifier else {
            preconditionFailure("번들 ID 가 없습니다. Keychain 서비스 이름과 로그 subsystem 을 정할 수 없습니다.")
        }

        let diagnosticSink = Self.makeDiagnosticSink(
            firebaseDecision: firebaseDecision,
            logger: Logger(subsystem: bundleIdentifier, category: LogCategory.diagnostics)
        )
        // 생성 클라이언트를 부르는 Repository 가 함께 쓴다. 같은 실패의 중복 억제를 앱 전체에서 공유한다.
        let diagnosticReporter = DiagnosticReporter(sink: diagnosticSink)
        eventTracker = Self.makeEventTracker(
            firebaseDecision: firebaseDecision,
            logger: Logger(subsystem: bundleIdentifier, category: LogCategory.tracking)
        )
        featureFlags = Self.makeFeatureFlagProvider(firebaseDecision: firebaseDecision) {
            RemoteConfigFeatureFlagProvider.fetchAndActivate(
                logger: Logger(subsystem: bundleIdentifier, category: LogCategory.featureFlags)
            )
        }

        session = APIClientFactory.makeSession()
        let activityObserver = NetworkBreadcrumbAdapter(recorder: diagnosticSink)
        let authSession = Self.makeAuthSession(
            apiBaseURL: configuration.apiBaseURL,
            session: session,
            bundleIdentifier: bundleIdentifier,
            activityObserver: activityObserver
        )
        let client = APIClientFactory.make(
            baseURL: configuration.apiBaseURL,
            session: session,
            tokenProvider: authSession,
            logSubsystem: bundleIdentifier,
            activityObserver: activityObserver
        )
        let stub = Self.makeUITestAuth(arguments: ProcessInfo.processInfo.arguments)
        let auth: any AuthRepository & ReviewAuthRepository = stub?.auth ?? RemoteAuthRepository(
            client: client,
            session: authSession,
            providerStore: KeychainSignInProviderStore(service: bundleIdentifier),
            reporter: diagnosticReporter
        )
        (authRepository, reviewAuthRepository) = (auth, auth)
        memberRepositories = MemberRepositories(
            base: stub?.member ?? RemoteMemberRepository(client: client, reporter: diagnosticReporter)
        )
        termsRepository = stub?.terms ?? RemoteTermsRepository(client: client, reporter: diagnosticReporter)
        appConfigStore = Self.makeAppConfigStore(client, diagnosticReporter, stub: stub?.appConfig)
        let trips = Self.makeTripRepositories(client, diagnosticReporter, stub: stub)
        (tripRepository, invitationRepository, candidateRepository, scheduleRepository) = (trips, trips, trips, trips)
        (socialCredentialProvider, socialLoginURLHandlers) = Self.makeSocialLogin(configuration, stub: stub?.social)
        kakaoSharer = Self.makeKakaoSharer(configuration, isStubbed: stub != nil, reporter: diagnosticReporter)
    }

    /// 앱 설정을 받아 이 앱의 빌드 번호와 비교하는 저장소. UI 테스트면 서버 대신 스텁에서 받는다.
    private static func makeAppConfigStore(
        _ client: any APIProtocol,
        _ reporter: any DiagnosticReporting,
        stub: (any AppConfigRepository)?
    ) -> AppConfigStore {
        AppConfigStore(
            repository: stub ?? RemoteAppConfigRepository(client: client, reporter: reporter),
            build: AppConfiguration.buildNumber
        )
    }

    /// 토큰을 Keychain 에 두고, 401 갱신은 인증 미들웨어를 타지 않는 별도 클라이언트로 하는 세션을 만든다.
    private static func makeAuthSession(
        apiBaseURL: URL,
        session: URLSession,
        bundleIdentifier: String,
        activityObserver: any NetworkActivityObserving
    ) -> AuthSession {
        AuthSession(
            store: KeychainTokenStore(service: bundleIdentifier),
            refresh: APIClientFactory.makeTokenRefresh(
                baseURL: apiBaseURL,
                session: session,
                logSubsystem: bundleIdentifier,
                activityObserver: activityObserver
            ),
            // 만료 로그는 AuthSession 이 남긴다. 로그인 화면이 아직 없으므로 화면 전환은 범위 밖이다.
            logger: Logger(subsystem: bundleIdentifier, category: LogCategory.session)
        )
    }

    /// 키가 있는 소셜 SDK 만 초기화해 제공자별 어댑터로 묶는다. Apple 은 키가 필요 없어 항상 넣는다.
    ///
    /// 키가 없는 제공자는 어댑터가 없어 로그인 화면에서 "준비 중" 안내만 나온다. 키가 없어도 빌드·실행된다.
    /// 분기는 `AppContainerSocialLoginTests` 가 고정한다.
    /// - Parameter stub: UI 테스트의 스텁. 있으면 SDK 를 초기화하지 않고 자격 증명은 이것으로 받는다.
    ///   로컬에 키가 있어도 UI 테스트가 같은 조건으로 돈다.
    static func makeSocialLogin(
        _ configuration: AppConfiguration,
        stub: (any SocialCredentialProviding)?
    ) -> (provider: any SocialCredentialProviding, urlHandlers: [any SocialLoginURLHandling]) {
        if let stub {
            return (stub, [])
        }
        var providers: [SocialProvider: any SocialCredentialProviding] = [.apple: AppleCredentialProvider()]
        var urlHandlers: [any SocialLoginURLHandling] = []
        if let appKey = configuration.kakaoNativeAppKey {
            KakaoCredentialProvider.configureSDK(appKey: appKey)
            let kakao = KakaoCredentialProvider()
            providers[.kakao] = kakao
            urlHandlers.append(kakao)
        }
        if let naverLogin = configuration.naverLogin {
            NaverCredentialProvider.configureSDK(naverLogin)
            let naver = NaverCredentialProvider()
            providers[.naver] = naver
            urlHandlers.append(naver)
        }
        return (SocialCredentialRouter(providers: providers), urlHandlers)
    }

    /// 카카오톡 공유. `makeSocialLogin` 이 카카오 SDK 를 초기화하는 조건(앱 키가 있고 UI 테스트 스텁이 아님)과 같을 때만
    /// SDK 어댑터를 쓴다. 초기화 전 SDK 호출은 멈추므로 조건을 어긋나게 바꾸지 않는다.
    /// 분기는 `AppContainerKakaoShareTests` 가 고정한다.
    static func makeKakaoSharer(
        _ configuration: AppConfiguration,
        isStubbed: Bool,
        reporter: any DiagnosticReporting
    ) -> any TripKakaoSharing {
        guard !isStubbed, configuration.kakaoNativeAppKey != nil else { return UnavailableTripKakaoSharer() }
        return KakaoTripSharer(reporter: reporter)
    }

    /// 세션 상태를 따라 시작 단계를 바꾼다. `statuses` 가 끝날 때까지 돈다(앱에서는 끝나지 않는다).
    ///
    /// - 첫 상태는 저장된 세션이 있는지다. `waitForSplash` 가 끝나길 기다린 뒤 스플래시를 탭 또는 로그인 화면으로 넘긴다.
    ///   `waitForSplash` 는 구독과 함께 시작하므로 스플래시는 최소 시간과 첫 상태 중 늦은 쪽까지 보인다.
    /// - 이후 `.expired`·`.signedOut` 은 탭을 보고 있을 때만 로그인 화면으로 돌려보낸다(토큰 재발급 실패, 로그아웃).
    ///   이어서 `notices` 에 알린다. 사용자가 로그아웃을 시작하지 않았는데 만료됐으면 만료 토스트를 낸다.
    ///   약관 재동의 화면에서 온 `.expired` 도 같다. 그대로 두면 끝난 세션으로 동의를 되풀이하게 된다.
    ///   그 화면의 `.signedOut` 은 화면을 떠나며 스스로 끝낸 것이라 무시한다.
    ///   그 밖의 로그인 화면·스플래시에서 온 것은 무시하고 `notices` 도 건드리지 않는다.
    /// - 이후 `.signedIn` 으로는 화면을 바꾸지 않는다. 약관 재동의가 남은 로그인도 서버가 세션을 먼저 만들어 `.signedIn` 이
    ///   오므로, 로그인 완료는 로그인·약관 화면의 결과로만 정한다. 새 세션이니 `notices` 의 남은 로그아웃 표시만 지운다.
    ///   분기는 `AppContainerSessionPhaseTests` 가 고정한다.
    static func followSessionStatuses(
        _ statuses: AsyncStream<SessionStatus>,
        session: any SessionControlling,
        notices: SessionNotices,
        waitForSplash: @escaping @Sendable () async -> Void
    ) async {
        let splash = Task { await waitForSplash() }
        defer { splash.cancel() }
        var isInitialStatus = true
        for await status in statuses {
            if isInitialStatus {
                isInitialStatus = false
                await splash.value
                session.finishSplash(isSignedIn: status == .signedIn)
                continue
            }
            switch status {
            case .expired, .signedOut:
                let expiredDuringReagreement = status == .expired && session.isReagreeingToTerms
                guard session.phase == .signedIn || expiredDuringReagreement else { continue }
                session.signOut()
                notices.handleSessionEnded(expired: status == .expired)
            case .signedIn:
                notices.sessionStarted()
            }
        }
    }

    /// 약관 재동의 신호를 받을 때마다 재동의 화면으로 보낸다. `requests` 가 끝날 때까지 돈다(앱에서는 끝나지 않는다).
    ///
    /// `MemberRepositories.reagreementRequests` 는 스트림 하나라 루트에서 한 번만 부른다. 이 Task 가 취소되면
    /// 스트림이 끝나 이후 신호가 사라진다.
    /// 탭 단계가 아닐 때 온 신호(이미 재동의 중이거나 로그아웃한 뒤 늦게 도착한 응답)는 `requireTermsReagreement()` 가 무시한다.
    /// 분기는 `AppContainerTermsReagreementTests` 가 고정한다.
    static func followTermsReagreementRequests(_ requests: AsyncStream<Void>, session: any SessionControlling) async {
        for await _ in requests {
            session.requireTermsReagreement()
        }
    }

    /// UI 테스트가 로그인 결과 인자로 실행했으면 서버·소셜 SDK 대신 쓸 스텁 인증을 만든다. 아니면 `nil`.
    ///
    /// DEBUG 에서만 인자를 본다. 인자가 여럿이면 탈퇴 계정 → 가입 필요 → 바로 로그인 순으로 고른다
    /// (`AppContainerSocialLoginTests`).
    /// 스텁 세션의 첫 상태는 항상 `.signedOut` 이라 이전 실행의 Keychain 토큰으로 복원되지 않는다.
    /// 실제 토큰이 없으므로 여행·회원 저장소도 스텁이다. `UITestLaunchArgument.sampleEmptyHome` 이면 빈 목록을 준다.
    static func makeUITestAuth(arguments: [String]) -> UITestStubs? {
        #if DEBUG
            let signInResult: Result<SignInResult, AuthError>
            if arguments.contains(UITestLaunchArgument.sampleWithdrawnAccount) {
                signInResult = .failure(.withdrawnMember)
            } else if arguments.contains(UITestLaunchArgument.signupRequired) {
                signInResult = .success(.signupRequired(SignupToken(UITestAuthRepository.signupToken)))
            } else if arguments.contains(UITestLaunchArgument.skipOnboarding) {
                signInResult = .success(.completed)
            } else {
                return nil
            }
            let trip = UITestTripRepository(isEmpty: arguments.contains(UITestLaunchArgument.sampleEmptyHome))
            let auth = UITestAuthRepository(
                signInResult: signInResult,
                signOutEmitsExpiredFirst: arguments.contains(UITestLaunchArgument.signOutAfterExpiry)
            )
            let expiresOnMy = arguments.contains(UITestLaunchArgument.sessionExpiresOnMy)
            let member = UITestMemberRepository(
                expiringAuth: expiresOnMy ? auth : nil,
                requiresTermsAgreement: arguments.contains(UITestLaunchArgument.termsReagreementRequired)
            )
            return UITestStubs(
                auth: auth,
                terms: UITestTermsRepository(agreementMember: member),
                social: UITestSocialCredentialProvider(),
                trip: trip,
                member: member,
                appConfig: UITestAppConfigRepository(
                    requiresUpdate: arguments.contains(UITestLaunchArgument.updateRequired),
                    isReviewLoginEnabled: arguments.contains(UITestLaunchArgument.reviewLoginEnabled)
                )
            )
        #else
            return nil
        #endif
    }

    /// UI 테스트가 서버·소셜 SDK 대신 쓰는 저장소 묶음(`makeUITestAuth(arguments:)`).
    ///
    /// 묶음 자체는 Release 에도 컴파일되지만, 만드는 곳은 DEBUG 에서만 값을 돌려준다.
    struct UITestStubs {
        let auth: any AuthRepository & ReviewAuthRepository
        let terms: any TermsRepository
        let social: any SocialCredentialProviding
        /// 여행·초대·후보·일정을 한 인스턴스가 맡는다.
        let trip: any TripRepositories
        let member: any MemberRepository
        let appConfig: any AppConfigRepository
    }

    /// Firebase 를 초기화했으면 Crashlytics 로, 아니면 로그로만 남긴다. 건너뛴 이유를 로그로 남긴다.
    ///
    /// Release 에서 실제로 수집되는지가 이 분기로 정해지므로 테스트한다(`AppContainerDiagnosticSinkTests`).
    static func makeDiagnosticSink(
        firebaseDecision: FirebaseBootstrap.Decision,
        logger: Logger
    ) -> any DiagnosticEventSink & BreadcrumbRecording {
        switch firebaseDecision {
        case .configure:
            return CrashlyticsDiagnosticSink()
        case .skipDebug:
            logger.notice("Firebase 초기화 건너뜀(Debug 빌드). 진단은 로그로만 남깁니다.")
        case .skipMissingConfigFile:
            logger.notice("Firebase 초기화 건너뜀(설정 파일 없음). 진단은 로그로만 남깁니다.")
        }
        return LoggerDiagnosticSink(logger: logger)
    }

    /// Firebase 를 초기화했으면 Analytics 로, 아니면 로그로만 남긴다.
    ///
    /// 건너뛴 이유는 `makeDiagnosticSink` 가 이미 남기므로 여기서는 남기지 않는다(`AppContainerEventTrackerTests`).
    static func makeEventTracker(firebaseDecision: FirebaseBootstrap.Decision, logger: Logger) -> any EventTracking {
        switch firebaseDecision {
        case .configure:
            FirebaseEventTracker()
        case .skipDebug, .skipMissingConfigFile:
            LoggerEventTracker(logger: logger)
        }
    }

    /// Firebase 를 초기화했으면 원격 값을 받기 시작하고 Remote Config 값을, 아니면 선언된 기본값을 쓴다.
    ///
    /// 받기 시작과 제공자 선택을 한 `switch` 에서 정한다. 둘이 어긋나면 Release 에서 값을 한 번도 받지 않은 채
    /// Remote Config 를 읽게 된다. 분기는 `AppContainerFeatureFlagProviderTests` 가 고정한다.
    /// - Parameter startFetch: `.configure` 일 때만 곧바로 한 번 부른다.
    static func makeFeatureFlagProvider(
        firebaseDecision: FirebaseBootstrap.Decision,
        startFetch: () -> Void
    ) -> any FeatureFlagProviding {
        switch firebaseDecision {
        case .configure:
            startFetch()
            return RemoteConfigFeatureFlagProvider()
        case .skipDebug, .skipMissingConfigFile:
            return DefaultFeatureFlagProvider()
        }
    }
}

private enum LogCategory {
    static let session = "Session"
    static let diagnostics = "Diagnostics"
    static let tracking = "Tracking"
    static let featureFlags = "FeatureFlags"
}
