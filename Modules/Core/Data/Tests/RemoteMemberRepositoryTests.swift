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
    private let response = Components.Schemas.MemberResponse(
        memberId: 7,
        nickname: "여행자1234",
        profile: .init(icon: .charMomo)
    )
    private let member = Member(
        id: 7,
        nickname: "여행자1234",
        profile: .charMomo
    )
    private let errorBody = Components.Schemas.ErrorResponse(code: "CODE", message: "")

    @Test("내 정보 200 응답을 도메인 회원으로 변환한다")
    func fetchMe_ok_mapsToDomain() async throws {
        let repository = makeRepository(StubAPI(getMe: .success(.ok(.init(body: .json(response))))))

        let member = try await repository.fetchMe()

        #expect(member == self.member)
    }

    @Test("내 정보 403 TERMS_NOT_AGREED 는 termsNotAgreed 로 바뀐다")
    func fetchMe_forbiddenTermsNotAgreed_throwsTermsNotAgreed() async {
        let body = Components.Schemas.ErrorResponse(code: "TERMS_NOT_AGREED", message: "")
        let repository = makeRepository(StubAPI(getMe: .success(.forbidden(.init(body: .json(body))))))

        await #expect(throws: MemberError.termsNotAgreed) {
            try await repository.fetchMe()
        }
    }

    @Test("내 정보 403 의 다른 code 는 재동의가 아니라 unavailable 이다")
    func fetchMe_forbiddenOtherCode_throwsUnavailable() async {
        let repository = makeRepository(StubAPI(getMe: .success(.forbidden(.init(body: .json(errorBody))))))

        await #expect(throws: MemberError.unavailable) {
            try await repository.fetchMe()
        }
        #expect(reporter.reported.isEmpty)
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

    @Test("프로필 변경은 닉네임·아이콘을 보내고 200 응답을 도메인 회원으로 변환한다")
    func updateProfile_ok_sendsProfileAndMapsToDomain() async throws {
        let client = StubAPI(updateProfile: .success(.ok(.init(body: .json(response)))))
        let repository = makeRepository(client)

        let updated = try await repository.updateProfile(
            nickname: "부산가자",
            profile: .colorPeach
        )

        #expect(updated == member)
        let inputs = await client.recorder.updateProfileInputs
        if case let .json(body) = inputs.first?.body {
            #expect(body == .init(icon: .colorPeach, nickname: "부산가자"))
        } else {
            Issue.record("프로필 변경 요청 본문이 없다")
        }
    }

    @Test("프로필 변경 409 는 duplicateNickname 으로 바뀐다")
    func updateProfile_conflict_throwsDuplicateNickname() async {
        let repository = makeRepository(StubAPI(updateProfile: .success(.conflict(.init(body: .json(errorBody))))))

        await #expect(throws: MemberError.duplicateNickname) {
            try await repository.updateProfile(nickname: "중복", profile: member.profile)
        }
    }

    @Test("프로필 변경 400 은 invalidProfile 로 바뀐다")
    func updateProfile_badRequest_throwsInvalidProfile() async {
        let repository = makeRepository(StubAPI(updateProfile: .success(.badRequest(.init(body: .json(errorBody))))))

        await #expect(throws: MemberError.invalidProfile) {
            try await repository.updateProfile(nickname: "a", profile: member.profile)
        }
    }

    @Test("프로필 변경 403 은 명세 밖이라 code 와 상관없이 unavailable 이다")
    func updateProfile_undocumentedForbidden_throwsUnavailable() async {
        let output = Operations.UpdateProfile.Output.undocumented(statusCode: 403, UndocumentedPayload())
        let repository = makeRepository(StubAPI(updateProfile: .success(output)))

        await #expect(throws: MemberError.unavailable) {
            try await repository.updateProfile(nickname: "a", profile: member.profile)
        }
    }

    @Test("프로필 아이콘 12가지를 모두 같은 도메인 값으로 바꾼다", arguments: zip(
        Components.Schemas.ProfileResponse.IconPayload.allCases,
        MemberProfile.allCases
    ))
    func iconPayload_toDomain_mapsEveryCase(
        payload: Components.Schemas.ProfileResponse.IconPayload,
        expected: MemberProfile
    ) async throws {
        var response = response
        response.profile = .init(icon: payload)
        let repository = makeRepository(StubAPI(getMe: .success(.ok(.init(body: .json(response))))))

        #expect(try await repository.fetchMe().profile == expected)
    }

    @Test("프로필 변경은 아이콘 12가지를 모두 같은 이름표로 보낸다", arguments: zip(
        MemberProfile.allCases,
        Components.Schemas.ProfileUpdateRequest.IconPayload.allCases
    ))
    func updateProfile_icon_sendsMatchingLabel(
        profile: MemberProfile,
        expected: Components.Schemas.ProfileUpdateRequest.IconPayload
    ) async throws {
        let client = StubAPI(updateProfile: .success(.ok(.init(body: .json(response)))))
        let repository = makeRepository(client)

        _ = try await repository.updateProfile(nickname: "부산가자", profile: profile)

        let inputs = await client.recorder.updateProfileInputs
        guard case let .json(body) = inputs.first?.body else {
            Issue.record("프로필 변경 요청 본문이 없다")
            return
        }
        #expect(body.icon == expected)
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
