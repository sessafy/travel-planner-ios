//
//  RemoteAuthRepositoryWithdrawTests.swift
//  DataTests
//

@testable import Auth
import AuthTesting
import Data
import DiagnosticsTesting
import Domain
import Foundation
import Networking
import OpenAPIRuntime
import Testing

@Suite("RemoteAuthRepository 탈퇴", .timeLimit(.minutes(1)))
struct RemoteAuthRepositoryWithdrawTests {
    private let reporter = SpyDiagnosticReporter()

    @Test("탈퇴는 네이버 access token 을 본문에 담아 보낸다")
    func withdraw_sendsNaverAccessToken() async throws {
        let store = InMemoryTokenStore(tokens: AuthTokens(accessToken: "access", refreshToken: "refresh"))
        let client = StubAPI(withdraw: .success(.noContent(.init())))
        let repository = makeRepository(store: store, client: client)

        try await repository.withdraw(naverAccessToken: "naver-token")

        let inputs = await client.recorder.withdrawInputs
        if case let .json(body) = inputs.first?.body {
            #expect(body.naverAccessToken == "naver-token")
        } else {
            Issue.record("탈퇴 요청 본문이 없다")
        }
    }

    @Test("탈퇴에 성공하면 저장소를 비우고 signedOut 을 알린다")
    func withdraw_noContent_clearsSession() async throws {
        let store = InMemoryTokenStore(tokens: AuthTokens(accessToken: "access", refreshToken: "refresh"))
        let repository = makeRepository(store: store, client: StubAPI(withdraw: .success(.noContent(.init()))))
        var statuses = await repository.sessionStatuses().makeAsyncIterator()
        _ = await statuses.next() // 현재 상태(.signedIn)

        try await repository.withdraw(naverAccessToken: nil)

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

        try await repository.withdraw(naverAccessToken: nil)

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
            try await repository.withdraw(naverAccessToken: nil)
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

        _ = try? await repository.withdraw(naverAccessToken: nil)

        #expect(reporter.reported.map(\.operationID) == ["withdraw"])
    }

    private func makeRepository(store: any TokenStore, client: StubAPI) -> RemoteAuthRepository {
        // 탈퇴는 갱신하지 않는다.
        let session = AuthSession(store: store, refresh: { _ in throw AuthenticationError.refreshFailed })
        return RemoteAuthRepository(
            client: client,
            session: session,
            providerStore: InMemorySignInProviderStore(),
            reporter: reporter
        )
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
