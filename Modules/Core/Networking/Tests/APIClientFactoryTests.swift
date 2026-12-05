//
//  APIClientFactoryTests.swift
//  NetworkingTests
//

import Auth
import Foundation
@testable import Networking
import OpenAPIRuntime
import Testing

@Suite("APIClientFactory refresh 응답 매핑")
struct APIClientFactoryTests {
    @Test("200 응답은 토큰으로 바뀐다")
    func refreshTokens_ok_returnsTokens() async throws {
        let response = Components.Schemas.TokenResponse(accessToken: "new-access", refreshToken: "new-refresh")
        let client = StubRefreshAPI(output: .ok(.init(body: .json(response))))

        let tokens = try await APIClientFactory.refreshTokens(using: client, refreshToken: "old-refresh")

        #expect(tokens == AuthTokens(accessToken: "new-access", refreshToken: "new-refresh"))
    }

    @Test("거절과 명세 밖 응답을 구분한다", arguments: [
        RejectedResponse.badRequest,
        RejectedResponse.unauthorized,
        RejectedResponse.undocumented,
    ])
    private func refreshTokens_nonOK_throwsMatchingError(response: RejectedResponse) async {
        let client = StubRefreshAPI(output: response.output)

        await #expect(throws: response.expectedError) {
            try await APIClientFactory.refreshTokens(using: client, refreshToken: "old-refresh")
        }
    }
}

/// 매핑 테스트의 인자. 기대 에러가 로그아웃(`sessionExpired`)과 토큰 유지(`refreshFailed`)를 가른다.
private enum RejectedResponse: Sendable, CustomTestStringConvertible {
    case badRequest
    case unauthorized
    case undocumented

    var output: Operations.Refresh.Output {
        let error = Components.Schemas.ErrorResponse(code: "rejected", message: "")
        switch self {
        case .badRequest:
            return .badRequest(.init(body: .json(error)))
        case .unauthorized:
            return .unauthorized(.init(body: .json(error)))
        case .undocumented:
            return .undocumented(statusCode: 500, UndocumentedPayload())
        }
    }

    var expectedError: AuthenticationError {
        switch self {
        case .badRequest, .unauthorized:
            .sessionExpired
        case .undocumented:
            .refreshFailed
        }
    }

    var testDescription: String {
        switch self {
        case .badRequest:
            "400"
        case .unauthorized:
            "401"
        case .undocumented:
            "명세에 없는 500"
        }
    }
}

/// refresh 만 응답하는 `APIProtocol`. 나머지 operation 은 기록 후 실패한다.
private struct StubRefreshAPI: APIProtocol {
    let output: Operations.Refresh.Output

    func refresh(_: Operations.Refresh.Input) async throws -> Operations.Refresh.Output {
        output
    }

    func login(_: Operations.Login.Input) async throws -> Operations.Login.Output {
        try unexpected("login")
    }

    func logout(_: Operations.Logout.Input) async throws -> Operations.Logout.Output {
        try unexpected("logout")
    }

    func getMe(_: Operations.GetMe.Input) async throws -> Operations.GetMe.Output {
        try unexpected("getMe")
    }

    func updateNickname(_: Operations.UpdateNickname.Input) async throws -> Operations.UpdateNickname.Output {
        try unexpected("updateNickname")
    }

    func withdraw(_: Operations.Withdraw.Input) async throws -> Operations.Withdraw.Output {
        try unexpected("withdraw")
    }

    func getTerms(_: Operations.GetTerms.Input) async throws -> Operations.GetTerms.Output {
        try unexpected("getTerms")
    }

    func agree(_: Operations.Agree.Input) async throws -> Operations.Agree.Output {
        try unexpected("agree")
    }

    private func unexpected<Output>(_ operationID: String) throws -> Output {
        Issue.record("이 테스트는 \(operationID) 를 호출하지 않아야 한다")
        throw UnexpectedCall()
    }
}

private struct UnexpectedCall: Error {}
