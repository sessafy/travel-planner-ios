//
//  RemoteAuthRepositoryTests.swift
//  DataTests
//

@testable import Auth
import AuthTesting
import Data
import Diagnostics
import DiagnosticsTesting
import Domain
import Foundation
import Networking
import OpenAPIRuntime
import Testing

@Suite("RemoteAuthRepository", .timeLimit(.minutes(1)))
struct RemoteAuthRepositoryTests {
    private let reporter = SpyDiagnosticReporter()
    private let store = InMemoryTokenStore()

    @Test("200 응답이면 토큰을 저장하고 signedIn 을 알린다")
    func signIn_ok_storesTokensInSession() async throws {
        let repository = makeRepository(login: .success(.ok(.init(body: .json(loginResponse(termsRequired: false))))))
        var statuses = await repository.sessionStatuses().makeAsyncIterator()
        _ = await statuses.next() // 현재 상태(.signedOut)

        _ = try await repository.signIn(with: kakao)

        #expect(await store.tokens == AuthTokens(accessToken: "access", refreshToken: "refresh"))
        #expect(await statuses.next() == .signedIn)
    }

    @Test("약관 동의가 필요하면 termsAgreementRequired 를 돌려준다")
    func signIn_ok_termsRequired_returnsTermsAgreementRequired() async throws {
        let repository = makeRepository(login: .success(.ok(.init(body: .json(loginResponse(termsRequired: true))))))

        let result = try await repository.signIn(with: kakao)

        #expect(result == .termsAgreementRequired)
    }

    @Test("약관 동의가 필요 없으면 completed 를 돌려준다")
    func signIn_ok_termsNotRequired_returnsCompleted() async throws {
        let repository = makeRepository(login: .success(.ok(.init(body: .json(loginResponse(termsRequired: false))))))

        let result = try await repository.signIn(with: kakao)

        #expect(result == .completed)
    }

    @Test("401 응답은 socialAuthenticationFailed 로 바뀌고 저장·보고하지 않는다")
    func signIn_unauthorized_throwsSocialAuthenticationFailed() async {
        let error = Components.Schemas.ErrorResponse(code: "SOCIAL_AUTH_FAILED", message: "")
        let repository = makeRepository(login: .success(.unauthorized(.init(body: .json(error)))))

        await #expect(throws: AuthError.socialAuthenticationFailed) {
            try await repository.signIn(with: kakao)
        }
        #expect(await store.saveCount == 0)
        #expect(reporter.reported.isEmpty)
    }

    @Test("400 과 명세에 없는 응답은 unavailable 로 바뀌고 서버가 기록하므로 보고하지 않는다", arguments: [
        Operations.Login.Output.badRequest(.init(body: .json(.init(code: "BAD_REQUEST", message: "")))),
        Operations.Login.Output.undocumented(statusCode: 500, UndocumentedPayload()),
    ])
    func signIn_badRequestOrUndocumented_throwsUnavailable(output: Operations.Login.Output) async {
        let repository = makeRepository(login: .success(output))

        await #expect(throws: AuthError.unavailable) {
            try await repository.signIn(with: kakao)
        }
        #expect(reporter.reported.isEmpty)
    }

    @Test("보고 대상 전송 실패는 login 요약을 한 번 보고하고 unavailable 로 바뀐다")
    func signIn_transportFailure_reportsAndThrowsUnavailable() async {
        let cause = URLError(.cannotConnectToHost)
        let repository = makeRepository(login: .failure(wrappedByRuntime(cause, operationID: "login")))

        await #expect(throws: AuthError.unavailable) {
            try await repository.signIn(with: kakao)
        }
        #expect(reporter.reported == [DiagnosticFailure(
            operationID: "login",
            errorType: "URLError",
            errorCode: cause.code.rawValue,
            summary: "URLError(\(cause.code.rawValue))",
            requestID: nil
        )])
    }

    @Test("취소와 오프라인은 보고하지 않는다", arguments: [
        URLError.Code.cancelled,
        URLError.Code.notConnectedToInternet,
    ])
    func signIn_cancelledOrOffline_doesNotReport(code: URLError.Code) async {
        let repository = makeRepository(login: .failure(wrappedByRuntime(URLError(code), operationID: "login")))

        _ = try? await repository.signIn(with: kakao)

        #expect(reporter.reported.isEmpty)
    }

    @Test("Apple 로그인은 identity token 과 authorization code 를 보낸다")
    func signIn_apple_sendsAuthorizationCode() async throws {
        let client = StubAPI(login: .success(.ok(.init(body: .json(loginResponse(termsRequired: false))))))
        let repository = makeRepository(client: client)

        _ = try await repository.signIn(with: .apple(identityToken: "identity", authorizationCode: "code"))

        let expected = Components.Schemas.LoginRequest(authorizationCode: "code", provider: .apple, token: "identity")
        #expect(await client.recorder.loginInputs.map(\.body) == [.json(expected)])
    }

    @Test("카카오 로그인은 authorization code 를 nil 로 보낸다")
    func signIn_kakao_sendsNilAuthorizationCode() async throws {
        let client = StubAPI(login: .success(.ok(.init(body: .json(loginResponse(termsRequired: false))))))
        let repository = makeRepository(client: client)

        _ = try await repository.signIn(with: kakao)

        let expected = Components.Schemas.LoginRequest(authorizationCode: nil, provider: .kakao, token: "kakao-token")
        #expect(await client.recorder.loginInputs.map(\.body) == [.json(expected)])
    }

    @Test("서버 로그아웃이 성공하면 저장된 refresh token 을 보내고 저장소를 비우며 signedOut 을 알린다")
    func signOut_serverSucceeds_clearsSession() async throws {
        let store = InMemoryTokenStore(tokens: AuthTokens(accessToken: "access", refreshToken: "refresh"))
        let client = StubAPI(logout: .success(.noContent(.init())))
        let repository = makeRepository(store: store, client: client)
        var statuses = await repository.sessionStatuses().makeAsyncIterator()
        _ = await statuses.next() // 현재 상태(.signedIn)

        try await repository.signOut()

        #expect(await client.recorder.logoutInputs.map(\.body) == [.json(.init(refreshToken: "refresh"))])
        #expect(await store.tokens == nil)
        #expect(await statuses.next() == .signedOut)
    }

    @Test("서버 로그아웃이 실패 응답이어도 저장소를 비우고 보고하지 않는다", arguments: [
        Operations.Logout.Output.unauthorized(.init(body: .json(.init(code: "INVALID_TOKEN", message: "")))),
        Operations.Logout.Output.undocumented(statusCode: 500, UndocumentedPayload()),
    ])
    func signOut_serverFails_stillClearsSession(output: Operations.Logout.Output) async throws {
        let store = InMemoryTokenStore(tokens: AuthTokens(accessToken: "access", refreshToken: "refresh"))
        let repository = makeRepository(store: store, client: StubAPI(logout: .success(output)))

        try await repository.signOut()

        #expect(await store.tokens == nil)
        #expect(reporter.reported.isEmpty)
    }

    @Test("refresh token 이 없으면 서버를 부르지 않고 로그아웃한다")
    func signOut_noRefreshToken_skipsServerAndClearsSession() async throws {
        // StubAPI 에 logout 결과가 없으므로 호출되면 테스트가 실패한다.
        let repository = makeRepository(store: InMemoryTokenStore(), client: StubAPI())
        var statuses = await repository.sessionStatuses().makeAsyncIterator()
        _ = await statuses.next() // 현재 상태(.signedOut)

        try await repository.signOut()

        #expect(await statuses.next() == .signedOut)
    }

    @Test("refresh token 을 읽지 못하면 서버를 부르지 않고 로그아웃한다")
    func signOut_refreshTokenReadFails_skipsServerAndClearsSession() async throws {
        let tokens = AuthTokens(accessToken: "access", refreshToken: "refresh")
        let store = FailingTokenStore(tokens: tokens, failsLoad: true)
        // StubAPI 에 logout 결과가 없으므로 호출되면 테스트가 실패한다.
        let repository = makeRepository(store: store, client: StubAPI())
        var statuses = await repository.sessionStatuses().makeAsyncIterator()
        _ = await statuses.next() // 현재 상태(읽기 실패라 .signedOut)

        try await repository.signOut()

        #expect(await store.tokens == nil)
        #expect(await statuses.next() == .signedOut)
    }

    @Test("서버 로그아웃 전송 실패는 보고하고 저장소는 비운다")
    func signOut_transportFailure_reports() async throws {
        let store = InMemoryTokenStore(tokens: AuthTokens(accessToken: "access", refreshToken: "refresh"))
        let cause = URLError(.cannotConnectToHost)
        let client = StubAPI(logout: .failure(wrappedByRuntime(cause, operationID: "logout")))
        let repository = makeRepository(store: store, client: client)

        try await repository.signOut()

        #expect(reporter.reported.map(\.operationID) == ["logout"])
        #expect(await store.tokens == nil)
    }

    @Test("탈퇴에 성공하면 저장소를 비우고 signedOut 을 알린다")
    func withdraw_noContent_clearsSession() async throws {
        let store = InMemoryTokenStore(tokens: AuthTokens(accessToken: "access", refreshToken: "refresh"))
        let repository = makeRepository(store: store, client: StubAPI(withdraw: .success(.noContent(.init()))))
        var statuses = await repository.sessionStatuses().makeAsyncIterator()
        _ = await statuses.next() // 현재 상태(.signedIn)

        try await repository.withdraw()

        #expect(await store.tokens == nil)
        #expect(await statuses.next() == .signedOut)
    }

    @Test("탈퇴에 성공했는데 토큰 삭제가 실패해도 성공으로 끝나고 signedOut 을 알린다")
    func withdraw_noContentButStoreFails_succeedsAndEmitsSignedOut() async throws {
        let tokens = AuthTokens(accessToken: "access", refreshToken: "refresh")
        let store = FailingTokenStore(tokens: tokens, failsClear: true)
        let client = StubAPI(withdraw: .success(.noContent(.init())))
        let repository = makeRepository(store: store, client: client)
        var statuses = await repository.sessionStatuses().makeAsyncIterator()
        _ = await statuses.next() // 현재 상태(.signedIn)

        try await repository.withdraw()

        #expect(await statuses.next() == .signedOut)
        // 남은 토큰을 다시 읽지 않는지 확인한다. 읽었다면 로그아웃이 그 refresh token 으로 logout 을 부른다.
        // 삭제는 다시 실패하므로 unavailable 은 예상한 결과다.
        await #expect(throws: AuthError.unavailable) {
            try await repository.signOut()
        }
        #expect(await client.recorder.logoutInputs.isEmpty)
    }

    @Test("탈퇴가 실패하면 unavailable 을 던지고 세션을 유지한다", arguments: WithdrawFailure.allCases)
    func withdraw_failure_keepsSessionAndThrowsUnavailable(failure: WithdrawFailure) async {
        let tokens = AuthTokens(accessToken: "access", refreshToken: "refresh")
        let store = InMemoryTokenStore(tokens: tokens)
        let repository = makeRepository(store: store, client: StubAPI(withdraw: failure.result))

        await #expect(throws: AuthError.unavailable) {
            try await repository.withdraw()
        }
        #expect(await store.tokens == tokens)
    }

    @Test("탈퇴 전송 실패는 보고한다")
    func withdraw_transportFailure_reports() async {
        let cause = URLError(.cannotConnectToHost)
        let client = StubAPI(withdraw: .failure(wrappedByRuntime(cause, operationID: "withdraw")))
        let repository = makeRepository(
            store: InMemoryTokenStore(tokens: AuthTokens(accessToken: "access", refreshToken: "refresh")),
            client: client
        )

        _ = try? await repository.withdraw()

        #expect(reporter.reported.map(\.operationID) == ["withdraw"])
    }

    @Test("토큰 저장에 실패하면 unavailable 로 바뀌고 보고하지 않는다")
    func signIn_storeFails_throwsUnavailableWithoutReport() async {
        let repository = makeRepository(
            store: FailingTokenStore(tokens: nil, saveFailures: 1),
            login: .success(.ok(.init(body: .json(loginResponse(termsRequired: false)))))
        )

        await #expect(throws: AuthError.unavailable) {
            try await repository.signIn(with: kakao)
        }
        #expect(reporter.reported.isEmpty)
    }

    @Test("로그아웃 삭제에 실패하면 unavailable 로 바뀌지만 signedOut 은 온다")
    func signOut_storeFails_throwsUnavailableAndEmitsSignedOut() async {
        let repository = makeRepository(
            store: FailingTokenStore(tokens: AuthTokens(accessToken: "a", refreshToken: "r"), failsClear: true),
            client: StubAPI(logout: .success(.noContent(.init())))
        )
        var statuses = await repository.sessionStatuses().makeAsyncIterator()
        _ = await statuses.next() // 현재 상태(.signedIn)

        await #expect(throws: AuthError.unavailable) {
            try await repository.signOut()
        }
        #expect(await statuses.next() == .signedOut)
    }

    @Test("상태 구독을 취소하면 AuthSession 의 구독도 정리된다")
    func sessionStatuses_cancelled_releasesSessionSubscription() async {
        let session = makeSession(store: store)
        let repository = RemoteAuthRepository(client: StubAPI(), session: session, reporter: reporter)
        let statuses = await repository.sessionStatuses()
        let consumer = Task {
            for await _ in statuses {}
        }

        consumer.cancel()
        await consumer.value

        // 전달 Task 가 멈추지 않으면 여기서 끝나지 않아 시간 제한에 걸린다.
        await session.waitUntilNoSubscribers()
    }

    private let kakao = SocialCredential.kakao(accessToken: "kakao-token")

    private func loginResponse(termsRequired: Bool) -> Components.Schemas.LoginResponse {
        .init(accessToken: "access", refreshToken: "refresh", termsAgreementRequired: termsRequired)
    }

    private func makeRepository(
        store: (any TokenStore)? = nil,
        login: Result<Operations.Login.Output, any Error>? = nil
    ) -> RemoteAuthRepository {
        makeRepository(store: store, client: StubAPI(login: login))
    }

    private func makeRepository(store: (any TokenStore)? = nil, client: StubAPI) -> RemoteAuthRepository {
        RemoteAuthRepository(client: client, session: makeSession(store: store ?? self.store), reporter: reporter)
    }

    private func makeSession(store: any TokenStore) -> AuthSession {
        // 로그인·로그아웃은 갱신하지 않는다.
        AuthSession(store: store, refresh: { _ in throw AuthenticationError.refreshFailed })
    }

    /// 런타임이 호출부에 던지는 형태로 감싼다.
    private func wrappedByRuntime(_ error: any Error, operationID: String) -> ClientError {
        ClientError(
            operationID: operationID,
            operationInput: operationID,
            causeDescription: "Transport threw an error.",
            underlyingError: error
        )
    }
}

/// 탈퇴 실패 테스트의 인자. 어느 쪽이든 세션을 유지해야 한다.
enum WithdrawFailure: CaseIterable, Sendable, CustomTestStringConvertible {
    case unauthorized
    case undocumented
    case transport

    private static let serverErrorStatus = 500

    var result: Result<Operations.Withdraw.Output, any Error> {
        switch self {
        case .unauthorized:
            .success(.unauthorized(.init(body: .json(.init(code: "INVALID_TOKEN", message: "")))))
        case .undocumented:
            .success(.undocumented(statusCode: Self.serverErrorStatus, UndocumentedPayload()))
        case .transport:
            .failure(URLError(.timedOut))
        }
    }

    var testDescription: String {
        switch self {
        case .unauthorized:
            "401"
        case .undocumented:
            "명세에 없는 500"
        case .transport:
            "전송 실패"
        }
    }
}
