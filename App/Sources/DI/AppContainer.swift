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
import Persistence
import Tracking

/// 앱의 조립 지점(composition root).
///
/// 구현 타입(`APIClientFactory`, `AuthSession`, `KeychainTokenStore`, `RemoteAuthRepository`, `RemoteMemberRepository`,
/// `RemoteTermsRepository`, `RemoteTripRepository`, `PlaceholderItemRepository`, `CachedItemRepository`, `LocalSettingsRepository`,
/// `LocalDatabase`, `SwiftDataItemCache`, `UserDefaultsKeyValueStore`, `DiagnosticReporter`, `CrashlyticsDiagnosticSink`,
/// `LoggerDiagnosticSink`, `NetworkBreadcrumbAdapter`, `FirebaseEventTracker`, `LoggerEventTracker`,
/// `RemoteConfigFeatureFlagProvider`, `DefaultFeatureFlagProvider`)을
/// 아는 곳은 여기뿐이다.
/// 피처는 Domain 프로토콜만 받는다. 피처별 화면 생성은 `AppContainer+<Feature>.swift` 에 둔다.
@MainActor
final class AppContainer {
    /// 원격 결과를 오프라인 캐시에 남기고, 원격을 쓸 수 없으면 캐시를 돌려준다.
    let itemRepository: any ItemRepository
    /// 기기 안 설정(온보딩 완료 여부 등).
    let settingsRepository: any SettingsRepository
    /// 로그인·로그아웃과 세션 상태. 인증 미들웨어와 같은 `AuthSession` 을 쓴다. 로그인 상태가 아니게 되면 항목 캐시를 비운다.
    let authRepository: any AuthRepository
    /// 내 정보 조회, 프로필·마케팅 동의 변경. 세션은 `authRepository` 가 맡는다.
    let memberRepository: any MemberRepository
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
    /// 피처에 넘길 이벤트 기록기. 앱 전체에서 하나를 쓴다.
    let eventTracker: any EventTracking
    /// 피처에 넘길 플래그 제공자. 앱 전체에서 하나를 쓴다.
    let featureFlags: any FeatureFlagProviding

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
        let localDatabase = Self.makeLocalDatabase(reporter: diagnosticReporter)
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
        let cachedItemRepository = CachedItemRepository(
            remote: PlaceholderItemRepository(),
            cache: SwiftDataItemCache(database: localDatabase),
            reporter: diagnosticReporter
        )
        let arguments = ProcessInfo.processInfo.arguments
        itemRepository = Self.makeItemRepository(default: cachedItemRepository, arguments: arguments)
        let stub = Self.makeUITestAuth(arguments: arguments)
        authRepository = stub?.auth
            ?? RemoteAuthRepository(client: client, session: authSession, reporter: diagnosticReporter)
        memberRepository = stub?.member ?? RemoteMemberRepository(client: client, reporter: diagnosticReporter)
        termsRepository = stub?.terms ?? RemoteTermsRepository(client: client, reporter: diagnosticReporter)
        let trips = Self.makeTripRepositories(client, diagnosticReporter, stub: stub)
        (tripRepository, invitationRepository, candidateRepository, scheduleRepository) = (trips, trips, trips, trips)
        settingsRepository = LocalSettingsRepository(store: UserDefaultsKeyValueStore(), reporter: diagnosticReporter)
        (socialCredentialProvider, socialLoginURLHandlers) = Self.makeSocialLogin(configuration, stub: stub?.social)
        Self.startClearingItemCache(of: cachedItemRepository, whenSignedOutIn: authRepository)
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

    /// 세션 상태를 구독해 로그인 상태가 아니게 되거나 새로 로그인할 때마다 항목 캐시를 비운다. 세션 상태 스트림은 끝나지 않으므로 앱 수명 동안 돈다.
    ///
    /// 앱은 돌려받은 Task 를 버린다. 테스트는 끝나는 상태 스트림을 넘기고 Task 를 기다려 연결을 확인한다
    /// (`AppContainerItemCacheInvalidationTests`).
    @discardableResult
    static func startClearingItemCache(
        of repository: CachedItemRepository,
        whenSignedOutIn authRepository: any AuthRepository
    ) -> Task<Void, Never> {
        Task {
            await clearItemCacheWhenSignedOut(statuses: authRepository.sessionStatuses(), clear: repository.clearCache)
        }
    }

    /// 세션이 로그인 상태가 아니게 되거나(로그아웃·만료) 새로 로그인하면 항목 캐시를 비운다. `statuses` 가 끝날 때까지 돈다.
    ///
    /// 원격은 401 도 `.unavailable` 로 올리므로, 비우지 않으면 로그아웃 뒤나 다른 계정에서 이전 계정의 항목이 캐시에서 나온다.
    /// 첫 상태(현재 상태)가 `.signedOut` 이면 앱 시작 때도 비운다. 첫 `.signedIn` 은 저장된 세션을 찾은 것이라 비우지 않고,
    /// 그 뒤의 `.signedIn` 은 로그인이라 비운다. 로그아웃 없이 다른 계정으로 로그인할 수 있고, 로그아웃 뒤에 끝난
    /// 이전 계정의 요청이 캐시를 채웠을 수 있어서다. 분기는 `AppContainerItemCacheInvalidationTests` 가 고정한다.
    static func clearItemCacheWhenSignedOut(statuses: AsyncStream<SessionStatus>, clear: () async -> Void) async {
        var isInitialStatus = true
        for await status in statuses {
            defer { isInitialStatus = false }
            switch status {
            case .signedIn where isInitialStatus:
                continue
            case .signedIn, .signedOut, .expired:
                await clear()
            }
        }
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

    /// 세션 상태를 따라 시작 단계를 바꾼다. `statuses` 가 끝날 때까지 돈다(앱에서는 끝나지 않는다).
    ///
    /// - 첫 상태는 저장된 세션이 있는지다. `waitForSplash` 가 끝나길 기다린 뒤 스플래시를 탭 또는 로그인 화면으로 넘긴다.
    ///   `waitForSplash` 는 구독과 함께 시작하므로 스플래시는 최소 시간과 첫 상태 중 늦은 쪽까지 보인다.
    /// - 이후 `.expired`·`.signedOut` 은 탭을 보고 있을 때만 로그인 화면으로 돌려보낸다(토큰 재발급 실패, 로그아웃).
    /// - 이후 `.signedIn` 은 무시한다. 약관 재동의가 남은 로그인도 서버가 세션을 먼저 만들어 `.signedIn` 이 오므로,
    ///   로그인 완료는 로그인·약관 화면의 결과로만 정한다. 분기는 `AppContainerSessionPhaseTests` 가 고정한다.
    static func followSessionStatuses(
        _ statuses: AsyncStream<SessionStatus>,
        session: any SessionControlling,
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
                guard session.phase == .signedIn else { continue }
                session.signOut()
            case .signedIn:
                continue
            }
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
            return UITestStubs(
                auth: UITestAuthRepository(signInResult: signInResult),
                terms: UITestTermsRepository(),
                social: UITestSocialCredentialProvider(),
                trip: trip,
                member: UITestMemberRepository()
            )
        #else
            return nil
        #endif
    }

    /// UI 테스트가 서버·소셜 SDK 대신 쓰는 저장소 묶음(`makeUITestAuth(arguments:)`).
    ///
    /// 묶음 자체는 Release 에도 컴파일되지만, 만드는 곳은 DEBUG 에서만 값을 돌려준다.
    struct UITestStubs {
        let auth: any AuthRepository
        let terms: any TermsRepository
        let social: any SocialCredentialProviding
        /// 여행·초대·후보·일정을 한 인스턴스가 맡는다.
        let trip: any TripRepositories
        let member: any MemberRepository
    }

    /// UI 테스트가 `UITestLaunchArgument.stubItems` 로 실행했으면 고정 항목 저장소를, 아니면 `default` 를 쓴다.
    ///
    /// DEBUG 에서만 인자를 본다. Release 는 인자와 상관없이 `default` 다.
    /// 캐시 비우기 연결은 이 선택과 상관없이 실제 캐시 저장소에 붙는다. 분기는 `AppContainerItemRepositoryTests` 가 고정한다.
    static func makeItemRepository(default repository: any ItemRepository, arguments: [String]) -> any ItemRepository {
        #if DEBUG
            if arguments.contains(UITestLaunchArgument.stubItems) {
                return UITestItemRepository()
            }
        #endif
        return repository
    }

    /// 디스크 저장소를 연다. 열지 못하면 보고하고 메모리 저장소로 연다.
    ///
    /// 캐시 때문에 앱 실행이 막히면 안 된다. 폴백해도 캐시가 앱 수명 동안만 남을 뿐 동작은 원격만 쓸 때와 같다.
    /// 분기는 `AppContainerLocalDatabaseTests` 가 고정한다.
    /// - Parameter open: 저장소를 여는 방법. 테스트가 디스크 실패를 흉내 낼 때만 바꾼다.
    static func makeLocalDatabase(
        reporter: any DiagnosticReporting,
        open: (LocalDatabase.Location) throws(PersistenceError) -> LocalDatabase = LocalDatabase.init(location:)
    ) -> LocalDatabase {
        do {
            return try open(.onDisk)
        } catch {
            reporter.reportPersistenceFailure(error)
        }
        do {
            return try open(.inMemory)
        } catch {
            preconditionFailure("메모리 저장소도 열 수 없습니다(\(error)). 스키마 선언이 잘못됐습니다.")
        }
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
