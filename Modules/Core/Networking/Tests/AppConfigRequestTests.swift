//
//  AppConfigRequestTests.swift
//  NetworkingTests
//

import Auth
import AuthTesting
import Foundation
import HTTPTypes
@testable import Networking
import OpenAPIRuntime
import Testing

/// `GET /app/config` 가 실제로 어떤 요청으로 나가는지. 생성 클라이언트와 앱이 쓰는 공개 operation 목록을 함께 태운다.
@Suite("앱 설정 요청")
struct AppConfigRequestTests {
    @Test("저장된 토큰이 있어도 토큰 없이 build 쿼리를 붙여 보낸다")
    func getAppConfig_withStoredToken_sendsBuildWithoutAuthorization() async throws {
        let transport = RecordingTransport()
        let tokens = AuthTokens(accessToken: "access", refreshToken: "refresh")
        let session = AuthSession(store: InMemoryTokenStore(tokens: tokens), refresh: { _ in tokens })
        let client = Client(
            serverURL: URL(filePath: "/api"),
            transport: transport,
            middlewares: [AuthMiddleware(tokenProvider: session, publicOperationIDs: PublicOperation.ids)]
        )

        _ = try await client.getAppConfig(query: .init(build: 12))

        let requests = await transport.requests
        #expect(requests.map(\.path) == ["/app/config?build=12"])
        #expect(requests.map(\.headerFields[.authorization]) == [nil])
    }
}

/// 받은 요청을 기록하고 정상 설정을 돌려준다.
private actor RecordingTransport: ClientTransport {
    private(set) var requests: [HTTPRequest] = []

    func send(
        _ request: HTTPRequest,
        body _: HTTPBody?,
        baseURL _: URL,
        operationID _: String
    ) async throws -> (HTTPResponse, HTTPBody?) {
        requests.append(request)
        let response = HTTPResponse(status: .ok, headerFields: [.contentType: "application/json"])
        return (response, HTTPBody(#"{"reviewLoginEnabled": false, "minimumBuild": 1}"#))
    }
}
