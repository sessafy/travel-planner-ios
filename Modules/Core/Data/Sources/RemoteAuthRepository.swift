//
//  RemoteAuthRepository.swift
//  Data
//

import Auth
import Diagnostics
import Domain
import Networking

/// 서버에 로그인하고 토큰을 `AuthSession` 에 맡기는 `AuthRepository` 구현.
///
/// 로그인은 명세의 `login`, 가입은 `signup`, 로그아웃은 `logout`(최선을 다하는 서버 무효화) 뒤 로컬 토큰 삭제,
/// 탈퇴는 `withdraw` 를 부른다.
/// 토큰 저장·갱신·세션 상태는 `AuthSession` 이 맡는다. 인증 미들웨어와 같은 인스턴스를 써야 한다(App 이 조립한다).
/// 로그인에 쓴 소셜 제공자는 `SignInProviderStore` 에 보관하고 로그아웃·탈퇴하면 지운다(`signedInProvider()`).
/// 이 저장소의 실패는 로그인·로그아웃을 막지 않고 `reportKeychainFailure(_:)` 로 보고만 한다.
///
/// 보고 규칙: 생성 클라이언트를 부르는 `catch` 에서만 `reportNetworkFailure(_:)` 로
/// `NetworkFailure.describe(_:)` 판정을 거쳐 보고 대상만 보고한다.
/// 응답 디코딩 실패는 미들웨어에 보이지 않고 여기서만 잡히기 때문이다. 서버가 돌려준 응답(`.undocumented` 포함)은
/// 서버 로그에 남으므로 보고하지 않는다. 새 Repository 도 같은 규칙을 따른다.
///
/// 보고의 operation ID 는 실제로 실패한 요청이다. 토큰 갱신이 전송 단계에서 실패하면 refresh 클라이언트의
/// `ClientError` 가 다시 감싸지지 않고 올라오므로, 다른 operation 을 불렀어도 refresh operation 으로 찍힌다.
public struct RemoteAuthRepository: AuthRepository {
    private let client: any APIProtocol
    private let session: any SessionManaging
    private let providerStore: any SignInProviderStore
    private let reporter: any DiagnosticReporting

    public init(
        client: any APIProtocol,
        session: any SessionManaging,
        providerStore: any SignInProviderStore,
        reporter: any DiagnosticReporting
    ) {
        self.client = client
        self.session = session
        self.providerStore = providerStore
        self.reporter = reporter
    }

    public func signIn(with credential: SocialCredential) async throws(AuthError) -> SignInResult {
        let output: Operations.Login.Output
        do {
            output = try await client.login(body: .json(credential.loginRequest))
        } catch {
            // 전송 실패의 종류는 화면이 구분하지 않으므로 "다시 시도" 하나로 모은다.
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        let response: Components.Schemas.LoginResponse
        switch output {
        case let .ok(ok):
            // 지금 명세의 200 본문은 JSON 하나뿐이라 던지지 않는다. 콘텐츠 타입이 늘면 JSON 이 아닌 본문이 여기로 온다.
            guard let json = try? ok.body.json else {
                throw .unavailable
            }
            response = json
            // 가입이 필요해도 저장한다. 가입은 이 로그인이 받은 가입 토큰으로만 하므로 같은 제공자다.
            await saveProvider(credential.provider)
        case .unauthorized:
            // SOCIAL_AUTH_FAILED. 소셜 토큰이 만료됐거나 위조됐다.
            throw .socialAuthenticationFailed
        case .forbidden:
            // WITHDRAWN_MEMBER. 탈퇴한 지 30일이 안 된 소셜 계정이다.
            throw .withdrawnMember
        case .badRequest, .undocumented:
            // 서버가 돌려준 응답이라 서버 로그에 남는다. 클라이언트는 보고하지 않는다.
            throw .unavailable
        }

        if response.signupRequired {
            // 처음 온 사람. 서버는 회원을 저장하지 않았으므로 세션도 만들지 않는다.
            // 명세상 이때 signupToken 이 있다. 없으면 가입을 이어 갈 수 없어 다시 시도하게 한다.
            guard let signupToken = response.signupToken else {
                throw .unavailable
            }
            return .signupRequired(SignupToken(signupToken))
        }

        // 이미 가입한 회원. 명세상 이때 두 토큰이 있다.
        guard let accessToken = response.accessToken, let refreshToken = response.refreshToken else {
            throw .unavailable
        }
        try await startSession(with: AuthTokens(accessToken: accessToken, refreshToken: refreshToken))
        return response.termsAgreementRequired ? .termsAgreementRequired : .completed
    }

    public func signUp(with token: SignupToken, agreements: [TermsAgreement]) async throws(AuthError) {
        let body = Components.Schemas.SignupRequest(
            agreements: agreements.map { .init(agreed: $0.agreed, termsId: $0.termsID) },
            signupToken: token.rawValue
        )
        let output: Operations.Signup.Output
        do {
            output = try await client.signup(body: .json(body))
        } catch {
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        let response: Components.Schemas.TokenResponse
        switch output {
        case let .created(created):
            guard let json = try? created.body.json else {
                throw .unavailable
            }
            response = json
        case let .badRequest(badRequest):
            // 400 은 BAD_REQUEST(필수 값 누락)와 REQUIRED_TERMS_NOT_AGREED 두 가지라 code 로 나눈다.
            let code = try? badRequest.body.json.code
            throw code == ErrorCode.requiredTermsNotAgreed ? .requiredTermsNotAgreed : .unavailable
        case .unauthorized:
            // INVALID_SIGNUP_TOKEN. 가입용 임시 토큰이 만료(10분)됐거나 잘못됐다.
            throw .signupTokenExpired
        case .conflict:
            // ALREADY_SIGNED_UP. 다시 로그인하면 된다.
            throw .alreadySignedUp
        case .undocumented:
            throw .unavailable
        }

        try await startSession(with: AuthTokens(accessToken: response.accessToken, refreshToken: response.refreshToken))
    }

    /// 받은 토큰을 보관해 세션을 시작한다.
    private func startSession(with tokens: AuthTokens) async throws(AuthError) {
        do {
            try await session.signIn(with: tokens)
        } catch {
            // 토큰을 보관하지 못했거나(AuthSession 이 로그를 남긴다), 저장하는 동안 로그아웃이 먼저 끝났다.
            // 어느 쪽이든 로그인되지 않았으므로 사용자가 다시 시도하면 된다.
            throw .unavailable
        }
    }

    /// access token 이 만료된 채 로그아웃하면 서버 호출 중 미들웨어가 갱신을 시도한다. 갱신까지 거절되면
    /// `sessionStatuses()` 에 `.expired` 가 먼저 오고 이어서 `.signedOut` 이 온다. "세션 만료" 안내를 붙이는 화면은
    /// 사용자가 직접 로그아웃한 경우에 이 `.expired` 를 보여 주지 않도록 한다.
    public func signOut() async throws(AuthError) {
        await invalidateServerSession()
        await clearProvider()
        // 서버 호출 결과와 관계없이 로컬 세션을 지운다. 사용자가 로그아웃을 눌렀는데 남아 있으면 안 된다.
        do {
            try await session.signOut()
        } catch {
            // 메모리의 토큰은 이미 비웠고 `.signedOut` 도 알렸다. 남은 토큰은 이 프로세스에서 다시 읽지 않고
            // 다음 로그인 때 덮인다. 탈퇴(성공 처리)와 달리 던지는 이유: 같은 프로세스에서 다시 로그아웃하면
            // 삭제를 다시 시도할 수 있다. 화면은 이 에러가 아니라 `sessionStatuses()` 로 이동을 정한다(결정 기록 D9).
            throw .unavailable
        }
    }

    public func withdraw(naverAccessToken: String?) async throws(AuthError) {
        let output: Operations.Withdraw.Output
        do {
            output = try await client.withdraw(body: .json(.init(naverAccessToken: naverAccessToken)))
        } catch {
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        switch output {
        case .noContent:
            break
        case .unauthorized, .undocumented:
            // 계정이 남아 있으므로 세션을 유지한다. 로그아웃만 되면 사용자가 탈퇴된 줄 안다.
            // 서버가 돌려준 응답이라 서버 로그에 남는다. 클라이언트는 보고하지 않는다.
            throw .unavailable
        }

        await clearProvider()
        do {
            try await session.signOut()
        } catch {
            // 무시해도 된다. 서버 계정은 지워졌고 `.signedOut` 도 알렸다. 남은 토큰은 이 프로세스에서 다시 읽지 않고,
            // 다음 로그인 때 덮이며, 그 전에 재시작하면 서버가 거절해 만료 처리된다.
            // 탈퇴 자체는 성공이므로 실패로 알리면 사용자가 헷갈린다(결정 기록 D1).
        }
    }

    /// 서버에 refresh token 무효화를 요청한다. 최선을 다하는 시도라 실패해도 로그아웃을 막지 않는다.
    ///
    /// access token 이 만료돼 있으면 미들웨어가 갱신하면서 refresh token 이 바뀌어(rotation) 본문의 값이 옛 값이
    /// 될 수 있다. 그래서 응답 status 는 무시한다. 서버에 남은 토큰은 만료로 정리된다.
    private func invalidateServerSession() async {
        let refreshToken: String?
        do {
            refreshToken = try await session.currentRefreshToken()
        } catch {
            // 저장소를 읽지 못했다(AuthSession.currentRefreshToken() 이 로그를 남긴다).
            // 서버 무효화는 건너뛰고 로컬 삭제만 한다. 서버 토큰은 만료로 정리된다.
            return
        }
        guard let refreshToken else {
            // 이미 로그아웃·만료 상태라 무효화할 토큰이 없다.
            return
        }

        do {
            // 응답(204·401·명세 밖)은 무시한다. 어느 쪽이든 로컬 세션은 지우고, 서버 토큰은 만료로 정리된다.
            _ = try await client.logout(body: .json(.init(refreshToken: refreshToken)))
        } catch {
            reporter.reportNetworkFailure(error)
        }
    }

    public func signedInProvider() async -> SocialProvider? {
        do {
            return try await providerStore.load().flatMap(SocialProvider.init(storedValue:))
        } catch {
            // 읽지 못하면 모르는 것과 같다. 탈퇴는 가입 경로 없이 진행한다(AuthRepository.signedInProvider() 문서).
            reporter.reportKeychainFailure(error)
            return nil
        }
    }

    /// 로그인에 쓴 제공자를 보관한다. 최선을 다하는 저장이라 실패해도 로그인을 막지 않는다.
    private func saveProvider(_ provider: SocialProvider) async {
        do {
            try await providerStore.save(provider.storedValue)
        } catch {
            reporter.reportKeychainFailure(error)
            // 만료로 끝난 이전 세션의 값이 남아 있을 수 있다. 틀린 제공자로 탈퇴를 시도하느니 모르는 편(nil)이 낫다.
            // 지우기마저 실패하면 할 수 있는 일이 없다. 쓰는 곳은 약관 미동의 회원의 탈퇴뿐이다.
            await clearProvider()
        }
    }

    /// 세션이 끝날 때, 또는 새 값을 저장하지 못했을 때 보관한 제공자를 지운다. 최선을 다하는 삭제다.
    private func clearProvider() async {
        do {
            try await providerStore.clear()
        } catch {
            // 보고만 하고 넘어간다. 세션이 끝난 뒤에는 탈퇴할 수 없고, 다음 로그인이 같은 항목을 덮어쓴다.
            reporter.reportKeychainFailure(error)
        }
    }

    public func sessionStatuses() async -> AsyncStream<SessionStatus> {
        let states = await session.states()
        let (stream, continuation) = AsyncStream<SessionStatus>.makeStream()
        let forwarding = Task {
            for await state in states {
                continuation.yield(Self.status(from: state))
            }
            continuation.finish()
        }
        // 구독자가 떠나면 전달을 멈춘다. `states` 순회가 끝나면서 AuthSession 의 구독도 풀린다.
        continuation.onTermination = { _ in forwarding.cancel() }
        return stream
    }

    private static func status(from state: AuthSessionState) -> SessionStatus {
        switch state {
        case .signedIn:
            .signedIn
        case .signedOut:
            .signedOut
        case .expired:
            .expired
        }
    }
}

/// 실패 응답 `code` 중 같은 status 안에서 나눠야 하는 값.
private enum ErrorCode {
    static let requiredTermsNotAgreed = "REQUIRED_TERMS_NOT_AGREED"
}

/// 기기에 보관하는 제공자 값. 생성 타입의 raw value 에 묶지 않는다. 명세가 바뀌어도 보관한 값이 깨지지 않게 하기 위해서다.
private extension SocialProvider {
    init?(storedValue: String) {
        switch storedValue {
        case StoredProvider.kakao: self = .kakao
        case StoredProvider.naver: self = .naver
        case StoredProvider.apple: self = .apple
        default: return nil
        }
    }

    var storedValue: String {
        switch self {
        case .kakao: StoredProvider.kakao
        case .naver: StoredProvider.naver
        case .apple: StoredProvider.apple
        }
    }
}

private extension SocialCredential {
    /// 이 자격 증명을 준 소셜 제공자.
    var provider: SocialProvider {
        switch self {
        case .kakao: .kakao
        case .naver: .naver
        case .apple: .apple
        }
    }
}

private enum StoredProvider {
    static let kakao = "kakao"
    static let naver = "naver"
    static let apple = "apple"
}
