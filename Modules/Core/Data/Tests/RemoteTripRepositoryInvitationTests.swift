//
//  RemoteTripRepositoryInvitationTests.swift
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

@Suite("RemoteTripRepository 초대")
struct RemoteTripRepositoryInvitationTests {
    private let reporter = SpyDiagnosticReporter()
    private let tripID = TripID(SampleID.trip)

    // MARK: 미리보기

    @Test("미리보기 200 응답을 도메인 미리보기로 변환한다")
    func previewInvitation_ok_mapsPreview() async throws {
        let output = Operations.PreviewInvitation.Output.ok(.init(body: .json(previewResponse())))
        let repository = makeRepository(StubAPI(previewInvitation: .success(output)))

        let preview = try await repository.previewInvitation(code: SampleCode.open)

        #expect(preview == expectedPreview())
    }

    @Test("미리보기 요청 path 에 코드가 그대로 들어간다")
    func previewInvitation_request_sendsCodeInPath() async throws {
        let client = StubAPI(previewInvitation: .success(.ok(.init(body: .json(previewResponse())))))
        let repository = makeRepository(client)

        _ = try await repository.previewInvitation(code: SampleCode.open)

        #expect(await client.recorder.previewInvitationInputs.map(\.path.inviteCode) == [SampleCode.open])
    }

    @Test("미리보기 404 는 notFound 다")
    func previewInvitation_notFound_throwsNotFound() async {
        let body = errorBody("INVITE_CODE_NOT_FOUND")
        let output = Operations.PreviewInvitation.Output.notFound(.init(body: .json(body)))
        let repository = makeRepository(StubAPI(previewInvitation: .success(output)))

        await #expect(throws: InvitationError.notFound) {
            try await repository.previewInvitation(code: SampleCode.open)
        }
    }

    @Test("미리보기 410 은 tripDeleted 다")
    func previewInvitation_gone_throwsTripDeleted() async {
        let output = Operations.PreviewInvitation.Output.gone(.init(body: .json(errorBody("TRIP_DELETED"))))
        let repository = makeRepository(StubAPI(previewInvitation: .success(output)))

        await #expect(throws: InvitationError.tripDeleted) {
            try await repository.previewInvitation(code: SampleCode.open)
        }
    }

    @Test("미리보기의 문서에 없는 응답은 unavailable 이고 보고하지 않는다")
    func previewInvitation_undocumented_throwsUnavailableWithoutReport() async {
        let output = Operations.PreviewInvitation.Output.undocumented(
            statusCode: StatusCode.serverError,
            UndocumentedPayload()
        )
        let repository = makeRepository(StubAPI(previewInvitation: .success(output)))

        await #expect(throws: InvitationError.unavailable) {
            try await repository.previewInvitation(code: SampleCode.open)
        }
        #expect(reporter.reported.isEmpty)
    }

    @Test("미리보기 날짜가 명세 형식이 아니면 unavailable 이다")
    func previewInvitation_invalidDate_throwsUnavailable() async {
        var response = previewResponse()
        response.startDate = "2026/12/27"
        let repository = makeRepository(StubAPI(previewInvitation: .success(.ok(.init(body: .json(response))))))

        await #expect(throws: InvitationError.unavailable) {
            try await repository.previewInvitation(code: SampleCode.open)
        }
    }

    @Test("미리보기 전송 실패는 operation 을 보고하고 unavailable 이다")
    func previewInvitation_transportFailure_reportsAndThrowsUnavailable() async {
        let failure = wrappedByRuntime(URLError(.cannotConnectToHost), operationID: "previewInvitation")
        let repository = makeRepository(StubAPI(previewInvitation: .failure(failure)))

        await #expect(throws: InvitationError.unavailable) {
            try await repository.previewInvitation(code: SampleCode.open)
        }
        #expect(reporter.reported.map(\.operationID) == ["previewInvitation"])
    }

    // MARK: 참여

    @Test("참여 200 은 여행 상세를 돌려준다")
    func joinTrip_ok_returnsDetail() async throws {
        let repository = makeRepository(StubAPI(joinTrip: .success(.ok(.init(body: .json(detailResponse()))))))

        let detail = try await repository.joinTrip(code: SampleCode.open)

        #expect(detail.id == tripID)
        #expect(detail.myRole == .companion)
    }

    @Test("참여가 성공하면 joined 변경 하나를 보낸다")
    func joinTrip_ok_sendsJoined() async throws {
        let client = StubAPI(
            leaveTrip: .success(.noContent(.init())),
            joinTrip: .success(.ok(.init(body: .json(detailResponse()))))
        )
        let repository = makeRepository(client)
        var changes = await repository.tripChanges().makeAsyncIterator()

        _ = try await repository.joinTrip(code: SampleCode.open)
        // 뒤따르는 변경 하나로 "joined 가 하나만 왔다" 를 확인한다.
        try await repository.leaveTrip(id: tripID)

        #expect(await changes.next() == .joined(tripID))
        #expect(await changes.next() == .left(tripID))
    }

    @Test("참여 요청 path 에 코드가 그대로 들어간다")
    func joinTrip_request_sendsCodeInPath() async throws {
        let client = StubAPI(joinTrip: .success(.ok(.init(body: .json(detailResponse())))))
        let repository = makeRepository(client)

        _ = try await repository.joinTrip(code: SampleCode.open)

        #expect(await client.recorder.joinTripInputs.map(\.path.inviteCode) == [SampleCode.open])
    }

    @Test("참여 409 는 tripFull 이고 변경을 보내지 않는다")
    func joinTrip_conflict_throwsTripFullWithoutChange() async throws {
        let client = StubAPI(
            leaveTrip: .success(.noContent(.init())),
            joinTrip: .success(.conflict(.init(body: .json(errorBody("TRIP_FULL")))))
        )
        let repository = makeRepository(client)
        var changes = await repository.tripChanges().makeAsyncIterator()

        await #expect(throws: InvitationError.tripFull) {
            try await repository.joinTrip(code: SampleCode.open)
        }
        try await repository.leaveTrip(id: tripID)

        #expect(await changes.next() == .left(tripID))
    }

    @Test("참여 200 의 날짜가 명세 형식이 아니면 unavailable 이고 변경을 보내지 않는다")
    func joinTrip_okWithInvalidDate_throwsUnavailableWithoutChange() async throws {
        var response = detailResponse()
        response.startDate = "2026/12/27"
        let client = StubAPI(
            leaveTrip: .success(.noContent(.init())),
            joinTrip: .success(.ok(.init(body: .json(response))))
        )
        let repository = makeRepository(client)
        var changes = await repository.tripChanges().makeAsyncIterator()

        await #expect(throws: InvitationError.unavailable) {
            try await repository.joinTrip(code: SampleCode.open)
        }
        // 뒤따르는 변경 하나로 "실패는 보내지 않았다" 를 확인한다.
        try await repository.leaveTrip(id: tripID)

        #expect(await changes.next() == .left(tripID))
    }

    @Test("참여 404 는 notFound 다")
    func joinTrip_notFound_throwsNotFound() async {
        let output = Operations.JoinTrip.Output.notFound(.init(body: .json(errorBody("INVITE_CODE_NOT_FOUND"))))
        let repository = makeRepository(StubAPI(joinTrip: .success(output)))

        await #expect(throws: InvitationError.notFound) {
            try await repository.joinTrip(code: SampleCode.open)
        }
    }

    @Test("참여 410 은 문서에 없지만 tripDeleted 다")
    func joinTrip_gone_throwsTripDeleted() async {
        let output = Operations.JoinTrip.Output.undocumented(statusCode: StatusCode.gone, UndocumentedPayload())
        let repository = makeRepository(StubAPI(joinTrip: .success(output)))

        await #expect(throws: InvitationError.tripDeleted) {
            try await repository.joinTrip(code: SampleCode.open)
        }
    }

    @Test("참여 401 은 unavailable 이고 보고하지 않는다")
    func joinTrip_unauthorized_throwsUnavailableWithoutReport() async {
        let output = Operations.JoinTrip.Output.unauthorized(.init(body: .json(errorBody("UNAUTHORIZED"))))
        let repository = makeRepository(StubAPI(joinTrip: .success(output)))

        await #expect(throws: InvitationError.unavailable) {
            try await repository.joinTrip(code: SampleCode.open)
        }
        #expect(reporter.reported.isEmpty)
    }

    @Test("참여 전송 실패는 operation 을 보고하고 unavailable 이다")
    func joinTrip_transportFailure_reportsAndThrowsUnavailable() async {
        let failure = wrappedByRuntime(URLError(.cannotConnectToHost), operationID: "joinTrip")
        let repository = makeRepository(StubAPI(joinTrip: .failure(failure)))

        await #expect(throws: InvitationError.unavailable) {
            try await repository.joinTrip(code: SampleCode.open)
        }
        #expect(reporter.reported.map(\.operationID) == ["joinTrip"])
    }

    // MARK: 도우미

    private func makeRepository(_ client: StubAPI) -> RemoteTripRepository {
        RemoteTripRepository(client: client, reporter: reporter)
    }

    private func previewResponse() -> Components.Schemas.InvitationPreviewResponse {
        .init(
            candidateCount: 5,
            endDate: "2026-12-29",
            maxMemberCount: 4,
            memberCount: 2,
            plannerNickname: "여행가는구름",
            plannerProfile: .init(character: "CAT", color: "MINT"),
            region: .init(code: "51150", fullName: "강원 강릉", name: "강릉"),
            startDate: "2026-12-27",
            status: .confirmed,
            title: "강릉 바다",
            tripId: SampleID.trip
        )
    }

    private func expectedPreview() -> InvitationPreview {
        InvitationPreview(
            tripID: tripID,
            title: "강릉 바다",
            region: Region(code: "51150", name: "강릉", fullName: "강원 강릉"),
            startDate: testDate(2026, 12, 27),
            endDate: testDate(2026, 12, 29),
            phase: .confirmed,
            plannerNickname: "여행가는구름",
            plannerProfile: MemberProfile(color: "MINT", character: "CAT"),
            memberCount: 2,
            maxMemberCount: 4,
            candidateCount: 5
        )
    }

    private func detailResponse() -> Components.Schemas.TripDetailResponse {
        .init(
            endDate: "2026-12-29",
            inviteCode: SampleCode.open,
            maxMemberCount: 4,
            members: [],
            myRole: .companion,
            region: .init(code: "51150", fullName: "강원 강릉", name: "강릉"),
            startDate: "2026-12-27",
            status: .collecting,
            title: "강릉 바다",
            tripId: SampleID.trip
        )
    }

    private func errorBody(_ code: String) -> Components.Schemas.ErrorResponse {
        Components.Schemas.ErrorResponse(code: code, message: "")
    }

    private func wrappedByRuntime(_ error: any Error, operationID: String) -> ClientError {
        ClientError(
            operationID: operationID,
            operationInput: operationID,
            causeDescription: "Transport threw an error.",
            underlyingError: error
        )
    }
}

private enum SampleID {
    static let trip: Int64 = 101
}

private enum SampleCode {
    static let open = "K7Q2MX"
}

private enum StatusCode {
    static let gone = 410
    static let serverError = 500
}

/// 테스트 날짜 리터럴. 틀린 날짜는 테스트 코드의 오류다.
private func testDate(_ year: Int, _ month: Int, _ day: Int) -> LocalDate {
    guard let date = LocalDate(year: year, month: month, day: day) else {
        preconditionFailure("테스트 날짜가 틀렸다: \(year)-\(month)-\(day)")
    }
    return date
}
