//
//  RemoteAuthRepositoryReviewTests.swift
//  DataTests
//

import Auth
import AuthTesting
import Data
import Diagnostics
import DiagnosticsTesting
import Domain
import Foundation
import Networking
import OpenAPIRuntime
import Testing

@Suite("RemoteAuthRepository 심사용 로그인", .timeLimit(.minutes(1)))
struct RemoteAuthRepositoryReviewTests {
    private let reporter = SpyDiagnosticReporter()
    private let store = InMemoryTokenStore()

    @Test("200 응답이면 토큰을 저장하고 signedIn 을 알린다")
    func signInForReview_ok_startsSession() async throws {
        let repository = makeRepository(StubAPI(reviewLogin: .success(makeOK())))
        var statuses = await repository.sessionStatuses().makeAsyncIterator()
        _ = await statuses.next() // 현재 상태(.signedOut)

        try await repository.signInForReview(loginID: "id", password: "pw")

        #expect(await store.tokens == AuthTokens(accessToken: "access", refreshToken: "refresh"))
        #expect(await statuses.next() == .signedIn)
    }

    @Test("아이디와 비밀번호를 그대로 보낸다")
    func signInForReview_sendsCredentials() async throws {
        let client = StubAPI(reviewLogin: .success(makeOK()))

        try await makeRepository(client).signInForReview(loginID: "id", password: "pw")

        let expected = Components.Schemas.ReviewLoginRequest(loginId: "id", password: "pw")
        #expect(await client.recorder.reviewLoginInputs.map(\.body) == [.json(expected)])
    }

    /// 남은 값이 있으면 심사 계정의 탈퇴가 이전 소셜 제공자로 진행된다.
    @Test("이전 소셜 로그인의 가입 경로를 지운다")
    func signInForReview_ok_clearsStoredProvider() async throws {
        let providerStore = InMemorySignInProviderStore()
        try await providerStore.save("kakao")
        let repository = makeRepository(StubAPI(reviewLogin: .success(makeOK())), providerStore: providerStore)

        try await repository.signInForReview(loginID: "id", password: "pw")

        #expect(await repository.signedInProvider() == nil)
    }

    @Test("401 은 rejected 로 바뀌고 저장·보고하지 않는다")
    func signInForReview_unauthorized_throwsRejected() async {
        let error = Components.Schemas.ErrorResponse(code: "REVIEW_LOGIN_FAILED", message: "")
        let repository = makeRepository(StubAPI(reviewLogin: .success(.unauthorized(.init(body: .json(error))))))

        await #expect(throws: ReviewSignInError.rejected) {
            try await repository.signInForReview(loginID: "id", password: "wrong")
        }
        #expect(await store.saveCount == 0)
        #expect(reporter.reported.isEmpty)
    }

    @Test("400, 명세에 없는 응답, 토큰 없는 200 은 unavailable 로 바뀐다", arguments: [
        Operations.ReviewLogin.Output.badRequest(.init(body: .json(.init(code: "BAD_REQUEST", message: "")))),
        .undocumented(statusCode: 500, UndocumentedPayload()),
        .ok(.init(body: .json(.init(signupRequired: false, termsAgreementRequired: false)))),
    ])
    func signInForReview_unusableResponse_throwsUnavailable(output: Operations.ReviewLogin.Output) async {
        let repository = makeRepository(StubAPI(reviewLogin: .success(output)))

        await #expect(throws: ReviewSignInError.unavailable) {
            try await repository.signInForReview(loginID: "id", password: "pw")
        }
        #expect(await store.saveCount == 0)
    }

    @Test("전송 실패는 보고하고 unavailable 로 바뀐다")
    func signInForReview_transportFailure_reportsAndThrowsUnavailable() async {
        let failure = ClientError(
            operationID: "reviewLogin",
            operationInput: "reviewLogin",
            causeDescription: "Transport threw an error.",
            underlyingError: URLError(.cannotConnectToHost)
        )
        let repository = makeRepository(StubAPI(reviewLogin: .failure(failure)))

        await #expect(throws: ReviewSignInError.unavailable) {
            try await repository.signInForReview(loginID: "id", password: "pw")
        }
        #expect(reporter.reported.map(\.operationID) == ["reviewLogin"])
    }

    private func makeOK() -> Operations.ReviewLogin.Output {
        .ok(.init(body: .json(.init(
            accessToken: "access",
            refreshToken: "refresh",
            signupRequired: false,
            termsAgreementRequired: false
        ))))
    }

    private func makeRepository(
        _ client: StubAPI,
        providerStore: InMemorySignInProviderStore = InMemorySignInProviderStore()
    ) -> RemoteAuthRepository {
        RemoteAuthRepository(
            client: client,
            session: AuthSession(store: store, refresh: { _ in throw AuthenticationError.sessionExpired }),
            providerStore: providerStore,
            reporter: reporter
        )
    }
}
