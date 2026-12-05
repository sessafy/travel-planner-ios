//
//  RemoteMemberRepositoryTests.swift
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

@Suite("RemoteMemberRepository")
struct RemoteMemberRepositoryTests {
    private let reporter = SpyDiagnosticReporter()
    private let response = Components.Schemas.MemberResponse(memberId: 7, nickname: "여행자1234", provider: .naver)
    private let errorBody = Components.Schemas.ErrorResponse(code: "CODE", message: "")

    @Test("내 정보 200 응답을 도메인 회원으로 변환한다")
    func fetchMe_ok_mapsToDomain() async throws {
        let repository = makeRepository(StubAPI(getMe: .success(.ok(.init(body: .json(response))))))

        let member = try await repository.fetchMe()

        #expect(member == Member(id: 7, nickname: "여행자1234", provider: .naver))
    }

    @Test("내 정보 403 은 termsNotAgreed 로 바뀐다")
    func fetchMe_forbidden_throwsTermsNotAgreed() async {
        let repository = makeRepository(StubAPI(getMe: .success(.forbidden(.init(body: .json(errorBody))))))

        await #expect(throws: MemberError.termsNotAgreed) {
            try await repository.fetchMe()
        }
    }

    @Test("내 정보 401 은 unavailable 로 바뀌고 보고하지 않는다")
    func fetchMe_unauthorized_throwsUnavailable() async {
        let repository = makeRepository(StubAPI(getMe: .success(.unauthorized(.init(body: .json(errorBody))))))

        await #expect(throws: MemberError.unavailable) {
            try await repository.fetchMe()
        }
        #expect(reporter.reported.isEmpty)
    }

    @Test("내 정보 전송 실패는 getMe 를 보고하고 unavailable 로 바뀐다")
    func fetchMe_transportFailure_reportsAndThrowsUnavailable() async {
        let failure = wrappedByRuntime(URLError(.cannotConnectToHost), operationID: "getMe")
        let repository = makeRepository(StubAPI(getMe: .failure(failure)))

        await #expect(throws: MemberError.unavailable) {
            try await repository.fetchMe()
        }
        #expect(reporter.reported.map(\.operationID) == ["getMe"])
    }

    @Test("닉네임 수정 200 응답을 도메인 회원으로 변환한다")
    func updateNickname_ok_mapsToDomain() async throws {
        let repository = makeRepository(StubAPI(updateNickname: .success(.ok(.init(body: .json(response))))))

        let member = try await repository.updateNickname("여행자1234")

        #expect(member == Member(id: 7, nickname: "여행자1234", provider: .naver))
    }

    @Test("닉네임 수정 409 는 duplicateNickname 으로 바뀐다")
    func updateNickname_conflict_throwsDuplicateNickname() async {
        let repository = makeRepository(StubAPI(updateNickname: .success(.conflict(.init(body: .json(errorBody))))))

        await #expect(throws: MemberError.duplicateNickname) {
            try await repository.updateNickname("중복")
        }
    }

    @Test("닉네임 수정 400 은 invalidNickname 으로 바뀐다")
    func updateNickname_badRequest_throwsInvalidNickname() async {
        let repository = makeRepository(StubAPI(updateNickname: .success(.badRequest(.init(body: .json(errorBody))))))

        await #expect(throws: MemberError.invalidNickname) {
            try await repository.updateNickname("")
        }
    }

    @Test("닉네임 수정 403 은 termsNotAgreed 로 바뀐다")
    func updateNickname_forbidden_throwsTermsNotAgreed() async {
        let repository = makeRepository(StubAPI(updateNickname: .success(.forbidden(.init(body: .json(errorBody))))))

        await #expect(throws: MemberError.termsNotAgreed) {
            try await repository.updateNickname("여행자")
        }
    }

    @Test("소셜 로그인 종류를 모두 도메인 값으로 바꾼다", arguments: [
        (Components.Schemas.MemberResponse.ProviderPayload.kakao, SocialProvider.kakao),
        (.naver, .naver),
        (.apple, .apple),
    ])
    func providerPayload_toDomain_mapsEveryCase(
        payload: Components.Schemas.MemberResponse.ProviderPayload,
        expected: SocialProvider
    ) async throws {
        let response = Components.Schemas.MemberResponse(memberId: 1, nickname: "n", provider: payload)
        let repository = makeRepository(StubAPI(getMe: .success(.ok(.init(body: .json(response))))))

        #expect(try await repository.fetchMe().provider == expected)
    }

    private func makeRepository(_ client: StubAPI) -> RemoteMemberRepository {
        RemoteMemberRepository(client: client, reporter: reporter)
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
