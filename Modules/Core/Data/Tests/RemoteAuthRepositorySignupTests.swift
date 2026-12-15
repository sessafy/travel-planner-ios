//
//  RemoteAuthRepositorySignupTests.swift
//  DataTests
//

@testable import Auth
import AuthTesting
import Data
import DiagnosticsTesting
import Domain
import Networking
import OpenAPIRuntime
import Testing

@Suite("RemoteAuthRepository 가입", .timeLimit(.minutes(1)))
struct RemoteAuthRepositorySignupTests {
    private let reporter = SpyDiagnosticReporter()
    private let store = InMemoryTokenStore()
    private let agreements = [TermsAgreement(termsID: 1, agreed: true), TermsAgreement(termsID: 3, agreed: false)]
    private let kakao = SocialCredential.kakao(accessToken: "kakao-token")
    private let signupResponse = Components.Schemas.LoginResponse(
        accessToken: nil,
        refreshToken: nil,
        signupRequired: true,
        signupToken: "signup-token",
        termsAgreementRequired: false
    )

    @Test("처음 온 사람이면 세션 없이 signupRequired 와 가입용 토큰을 돌려준다")
    func signIn_signupRequired_returnsSignupTokenWithoutSession() async throws {
        let repository = makeRepository(client: StubAPI(login: .success(.ok(.init(body: .json(signupResponse))))))

        let result = try await repository.signIn(with: kakao)

        #expect(result == .signupRequired(SignupToken("signup-token")))
        #expect(await store.saveCount == 0)
    }

    @Test("가입이 필요한데 가입용 토큰이 없으면 unavailable 로 바뀐다")
    func signIn_signupRequiredWithoutToken_throwsUnavailable() async {
        var response = signupResponse
        response.signupToken = nil
        let repository = makeRepository(client: StubAPI(login: .success(.ok(.init(body: .json(response))))))

        await #expect(throws: AuthError.unavailable) {
            try await repository.signIn(with: kakao)
        }
        #expect(await store.saveCount == 0)
    }

    @Test("가입 201 이면 동의 내용과 토큰을 보내고, 받은 토큰을 저장해 signedIn 을 알린다")
    func signUp_created_sendsAgreementsAndStoresTokens() async throws {
        let client = StubAPI(signup: .success(.created(.init(body: .json(.init(accessToken: "a", refreshToken: "r"))))))
        let repository = makeRepository(client: client)
        var statuses = await repository.sessionStatuses().makeAsyncIterator()
        _ = await statuses.next() // 현재 상태(.signedOut)

        try await repository.signUp(with: SignupToken("signup-token"), agreements: agreements)

        let inputs = await client.recorder.signupInputs
        #expect(inputs.count == 1)
        if case let .json(body) = inputs.first?.body {
            #expect(body.signupToken == "signup-token")
            #expect(body.agreements == [.init(agreed: true, termsId: 1), .init(agreed: false, termsId: 3)])
        }
        #expect(await store.tokens == AuthTokens(accessToken: "a", refreshToken: "r"))
        #expect(await statuses.next() == .signedIn)
    }

    @Test("가입 실패 응답을 도메인 에러로 바꾸고 저장하지 않는다", arguments: SignupFailure.allCases)
    func signUp_failure_mapsToDomainError(failure: SignupFailure) async {
        let repository = makeRepository(client: StubAPI(signup: .success(failure.output)))

        await #expect(throws: failure.expected) {
            try await repository.signUp(with: SignupToken("t"), agreements: agreements)
        }
        #expect(await store.saveCount == 0)
        #expect(reporter.reported.isEmpty)
    }

    private func makeRepository(client: StubAPI) -> RemoteAuthRepository {
        let session = AuthSession(store: store, refresh: { _ in throw AuthenticationError.refreshFailed })
        return RemoteAuthRepository(
            client: client,
            session: session,
            providerStore: InMemorySignInProviderStore(),
            reporter: reporter
        )
    }
}

/// 가입 실패 응답과 기대하는 도메인 에러.
enum SignupFailure: CaseIterable, CustomTestStringConvertible, Sendable {
    case badRequest
    case requiredTermsNotAgreed
    case invalidSignupToken
    case alreadySignedUp
    case undocumented

    var output: Operations.Signup.Output {
        switch self {
        case .badRequest:
            .badRequest(.init(body: .json(.init(code: "BAD_REQUEST", message: ""))))
        case .requiredTermsNotAgreed:
            .badRequest(.init(body: .json(.init(code: "REQUIRED_TERMS_NOT_AGREED", message: ""))))
        case .invalidSignupToken:
            .unauthorized(.init(body: .json(.init(code: "INVALID_SIGNUP_TOKEN", message: ""))))
        case .alreadySignedUp:
            .conflict(.init(body: .json(.init(code: "ALREADY_SIGNED_UP", message: ""))))
        case .undocumented:
            .undocumented(statusCode: StatusCode.internalServerError, UndocumentedPayload())
        }
    }

    var expected: AuthError {
        switch self {
        case .badRequest, .undocumented:
            .unavailable
        case .requiredTermsNotAgreed:
            .requiredTermsNotAgreed
        case .invalidSignupToken:
            .signupTokenExpired
        case .alreadySignedUp:
            .alreadySignedUp
        }
    }

    var testDescription: String {
        switch self {
        case .badRequest:
            "400 BAD_REQUEST"
        case .requiredTermsNotAgreed:
            "400 REQUIRED_TERMS_NOT_AGREED"
        case .invalidSignupToken:
            "401 INVALID_SIGNUP_TOKEN"
        case .alreadySignedUp:
            "409 ALREADY_SIGNED_UP"
        case .undocumented:
            "명세에 없는 500"
        }
    }
}

private enum StatusCode {
    static let internalServerError = 500
}
