//
//  RemoteTermsRepositoryTests.swift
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

@Suite("RemoteTermsRepository")
struct RemoteTermsRepositoryTests {
    private let reporter = SpyDiagnosticReporter()
    private let errorBody = Components.Schemas.ErrorResponse(code: "CODE", message: "")

    @Test("약관 200 응답을 도메인 약관으로 변환한다")
    func fetchTerms_ok_mapsToDomain() async throws {
        let response = makeResponse(id: 1, type: .service, contentUrl: "https://example.com/terms/service")
        let repository = makeRepository(StubAPI(getTerms: .success(.ok(.init(body: .json([response]))))))

        let terms = try await repository.fetchTerms()

        let contentURL = try #require(URL(string: "https://example.com/terms/service"))
        #expect(terms == [Terms(
            id: 1,
            kind: .service,
            title: "약관",
            version: 2,
            isRequired: true,
            contentURL: contentURL
        )])
    }

    @Test("약관 종류를 모두 도메인 값으로 바꾼다", arguments: [
        (Components.Schemas.TermsResponse._TypePayload.service, TermsKind.service),
        (.privacy, .privacy),
        (.age14, .age14),
        (.marketing, .marketing),
    ])
    func fetchTerms_ok_mapsEveryKind(type: Components.Schemas.TermsResponse._TypePayload, expected: TermsKind) async throws {
        let response = makeResponse(id: 1, type: type, contentUrl: "https://example.com/terms")
        let repository = makeRepository(StubAPI(getTerms: .success(.ok(.init(body: .json([response]))))))

        #expect(try await repository.fetchTerms().map(\.kind) == [expected])
    }

    @Test("약관 주소가 null 이면 주소 없는 약관으로 바꾼다")
    func fetchTerms_nullURL_mapsToNilContentURL() async throws {
        let response = makeResponse(id: 1, type: .age14, contentUrl: nil)
        let repository = makeRepository(StubAPI(getTerms: .success(.ok(.init(body: .json([response]))))))

        #expect(try await repository.fetchTerms().map(\.contentURL) == [nil])
    }

    @Test("약관 주소가 http(s) 절대 주소가 아니면 그 약관을 빼지 않고 invalidData 를 던진다", arguments: [
        "",
        "/terms/1",
        "terms page",
        "mailto:terms@example.com",
        "https://",
    ])
    func fetchTerms_invalidURL_throwsInvalidData(contentUrl: String) async {
        let responses = [
            makeResponse(id: 1, type: .service, contentUrl: "https://example.com/terms"),
            makeResponse(id: 2, type: .privacy, contentUrl: contentUrl),
        ]
        let repository = makeRepository(StubAPI(getTerms: .success(.ok(.init(body: .json(responses))))))

        await #expect(throws: TermsError.invalidData) {
            try await repository.fetchTerms()
        }
    }

    @Test("명세에 없는 응답은 unavailable 로 바뀌고 보고하지 않는다")
    func fetchTerms_undocumented_throwsUnavailable() async {
        let output = Operations.GetTerms.Output.undocumented(statusCode: 500, UndocumentedPayload())
        let repository = makeRepository(StubAPI(getTerms: .success(output)))

        await #expect(throws: TermsError.unavailable) {
            try await repository.fetchTerms()
        }
        #expect(reporter.reported.isEmpty)
    }

    @Test("동의 204 면 성공하고 동의 내용을 그대로 보낸다")
    func agree_noContent_sendsAgreements() async throws {
        let client = StubAPI(agree: .success(.noContent(.init())))
        let repository = makeRepository(client)

        try await repository.agree([
            TermsAgreement(termsID: 1, agreed: true),
            TermsAgreement(termsID: 3, agreed: false),
        ])

        let expected = Components.Schemas.TermsAgreementRequest(agreements: [
            .init(agreed: true, termsId: 1),
            .init(agreed: false, termsId: 3),
        ])
        #expect(await client.recorder.agreeInputs.map(\.body) == [.json(expected)])
    }

    @Test("동의 400 은 requiredTermsNotAgreed 로 바뀐다")
    func agree_badRequest_throwsRequiredTermsNotAgreed() async {
        let repository = makeRepository(StubAPI(agree: .success(.badRequest(.init(body: .json(errorBody))))))

        await #expect(throws: TermsError.requiredTermsNotAgreed) {
            try await repository.agree([TermsAgreement(termsID: 1, agreed: false)])
        }
    }

    @Test("동의 전송 실패는 agree 를 보고하고 unavailable 로 바뀐다")
    func agree_transportFailure_reportsAndThrowsUnavailable() async {
        let failure = wrappedByRuntime(URLError(.cannotConnectToHost), operationID: "agree")
        let repository = makeRepository(StubAPI(agree: .failure(failure)))

        await #expect(throws: TermsError.unavailable) {
            try await repository.agree([TermsAgreement(termsID: 1, agreed: true)])
        }
        #expect(reporter.reported.map(\.operationID) == ["agree"])
    }

    private func makeResponse(
        id: Int64,
        type: Components.Schemas.TermsResponse._TypePayload,
        contentUrl: String?
    ) -> Components.Schemas.TermsResponse {
        .init(contentUrl: contentUrl, required: true, termsId: id, title: "약관", _type: type, version: 2)
    }

    private func makeRepository(_ client: StubAPI) -> RemoteTermsRepository {
        RemoteTermsRepository(client: client, reporter: reporter)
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
