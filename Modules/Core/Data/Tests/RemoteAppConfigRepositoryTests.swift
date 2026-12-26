//
//  RemoteAppConfigRepositoryTests.swift
//  DataTests
//

import Data
import Diagnostics
import DiagnosticsTesting
import Domain
import Foundation
import Networking
import OpenAPIRuntime
import Testing

@Suite("RemoteAppConfigRepository")
struct RemoteAppConfigRepositoryTests {
    private let reporter = SpyDiagnosticReporter()

    @Test("200 응답을 도메인 설정으로 바꾼다", arguments: [true, false])
    func fetchConfig_ok_mapsToDomain(isReviewLoginEnabled: Bool) async throws {
        let repository = makeRepository(StubAPI(
            getAppConfig: .success(makeOK(reviewLoginEnabled: isReviewLoginEnabled, minimumBuild: 7))
        ))

        let config = try await repository.fetchConfig(build: 12)

        #expect(config == AppConfig(isReviewLoginEnabled: isReviewLoginEnabled, minimumBuild: 7))
    }

    @Test("빌드 번호를 build 쿼리로 보내고, 모르면 뺀다", arguments: [(12, Int32(12)), (nil, nil)] as [(Int?, Int32?)])
    func fetchConfig_build_sendsQuery(build: Int?, expected: Int32?) async throws {
        let client = StubAPI(getAppConfig: .success(makeOK(reviewLoginEnabled: false, minimumBuild: 1)))

        _ = try await makeRepository(client).fetchConfig(build: build)

        #expect(await client.recorder.getAppConfigInputs.map(\.query.build) == [expected])
    }

    @Test("400 은 unavailable 로 바뀌고 보고하지 않는다")
    func fetchConfig_badRequest_throwsUnavailable() async {
        let error = Components.Schemas.ErrorResponse(code: "BAD_REQUEST", message: "")
        let repository = makeRepository(StubAPI(getAppConfig: .success(.badRequest(.init(body: .json(error))))))

        await #expect(throws: AppConfigError.unavailable) {
            try await repository.fetchConfig(build: 12)
        }
        #expect(reporter.reported.isEmpty)
    }

    @Test("명세에 없는 응답은 unavailable 로 바뀌고 보고하지 않는다")
    func fetchConfig_undocumented_throwsUnavailable() async {
        let repository = makeRepository(StubAPI(
            getAppConfig: .success(.undocumented(statusCode: 500, UndocumentedPayload()))
        ))

        await #expect(throws: AppConfigError.unavailable) {
            try await repository.fetchConfig(build: 12)
        }
        #expect(reporter.reported.isEmpty)
    }

    @Test("전송 실패는 보고하고 unavailable 로 바뀐다")
    func fetchConfig_transportFailure_reportsAndThrowsUnavailable() async {
        let failure = ClientError(
            operationID: "getAppConfig",
            operationInput: "getAppConfig",
            causeDescription: "Transport threw an error.",
            underlyingError: URLError(.cannotConnectToHost)
        )
        let repository = makeRepository(StubAPI(getAppConfig: .failure(failure)))

        await #expect(throws: AppConfigError.unavailable) {
            try await repository.fetchConfig(build: 12)
        }
        #expect(reporter.reported.map(\.operationID) == ["getAppConfig"])
    }

    private func makeOK(reviewLoginEnabled: Bool, minimumBuild: Int32) -> Operations.GetAppConfig.Output {
        .ok(.init(body: .json(.init(reviewLoginEnabled: reviewLoginEnabled, minimumBuild: minimumBuild))))
    }

    private func makeRepository(_ client: StubAPI) -> RemoteAppConfigRepository {
        RemoteAppConfigRepository(client: client, reporter: reporter)
    }
}
