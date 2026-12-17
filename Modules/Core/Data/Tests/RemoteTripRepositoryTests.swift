//
//  RemoteTripRepositoryTests.swift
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

@Suite("RemoteTripRepository")
struct RemoteTripRepositoryTests {
    private let reporter = SpyDiagnosticReporter()
    private let region = Components.Schemas.RegionResponse(code: "51150", fullName: "강원 강릉", name: "강릉")
    private let tripID = TripID(SampleID.trip)

    // MARK: 성공 매핑

    @Test("내 여행 목록 200 응답을 순서대로 도메인 요약으로 변환한다")
    func fetchMyTrips_ok_mapsInOrder() async throws {
        let trips = [summaryResponse(id: 1, ended: false), summaryResponse(id: 2, status: .confirmed, ended: true)]
        let repository = makeRepository(StubAPI(getMyTrips: .success(.ok(.init(body: .json(.init(trips: trips)))))))

        let summaries = try await repository.fetchMyTrips()

        #expect(summaries.map(\.id) == [TripID(1), TripID(2)])
        #expect(summaries.map(\.phase) == [.collecting, .confirmed])
        #expect(summaries.map(\.isEnded) == [false, true])
    }

    @Test("요약의 지역과 날짜를 변환한다")
    func fetchMyTrips_ok_mapsRegionAndDates() async throws {
        let repository = makeRepository(StubAPI(getMyTrips: .success(.ok(.init(body: .json(
            .init(trips: [summaryResponse(id: 1, ended: false)])
        ))))))

        let summary = try #require(try await repository.fetchMyTrips().first)

        #expect(summary.region == Region(code: "51150", name: "강릉", fullName: "강원 강릉"))
        #expect(summary.startDate == testDate(2026, 12, 24))
        #expect(summary.endDate == testDate(2026, 12, 26))
    }

    @Test("날짜 문자열이 명세 형식이 아니면 unavailable 이다")
    func fetchMyTrips_malformedDate_throwsUnavailable() async {
        let trip = summaryResponse(id: 1, ended: false, startDate: "2026/12/24")
        let repository = makeRepository(StubAPI(getMyTrips: .success(.ok(.init(body: .json(.init(trips: [trip])))))))

        await #expect(throws: TripError.unavailable) {
            try await repository.fetchMyTrips()
        }
    }

    @Test("달력에 없는 날짜면 unavailable 이다")
    func fetchTrip_impossibleDate_throwsUnavailable() async {
        let detail = detailResponse(endDate: "2026-02-30")
        let repository = makeRepository(StubAPI(getTrip: .success(.ok(.init(body: .json(detail))))))

        await #expect(throws: TripError.unavailable) {
            try await repository.fetchTrip(id: tripID)
        }
    }

    @Test("여행 상세 200 응답의 참여자와 역할을 변환한다")
    func fetchTrip_ok_mapsParticipantsAndRole() async throws {
        let repository = makeRepository(StubAPI(getTrip: .success(.ok(.init(body: .json(detailResponse()))))))

        let detail = try await repository.fetchTrip(id: tripID)

        #expect(detail.participants == [
            TripParticipant(
                memberID: 7,
                nickname: "여행가는구름",
                profile: .charMomo,
                role: .planner
            ),
        ])
        #expect(detail.myRole == .companion)
        #expect(detail.maxMemberCount == 4)
        #expect(detail.inviteCode == "K7Q2MX")
    }

    @Test("여행 상세는 path 에 여행 식별자를 싣는다")
    func fetchTrip_sendsTripIDPath() async throws {
        let client = StubAPI(getTrip: .success(.ok(.init(body: .json(detailResponse())))))

        _ = try await makeRepository(client).fetchTrip(id: tripID)

        #expect(await client.recorder.getTripInputs.map(\.path.tripId) == [SampleID.trip])
    }

    @Test("지역 200 응답을 시·도 묶음으로 변환한다")
    func fetchRegions_ok_mapsGroups() async throws {
        let groups = [Components.Schemas.RegionGroupResponse(name: "강원", regions: [region])]
        let repository = makeRepository(StubAPI(getRegions: .success(.ok(.init(body: .json(groups))))))

        let regions = try await repository.fetchRegions()

        #expect(regions == [RegionGroup(name: "강원", regions: [Region(code: "51150", name: "강릉", fullName: "강원 강릉")])])
    }

    // MARK: 요청 입력

    @Test("만들기는 날짜를 yyyy-MM-dd 로, 지역 코드를 그대로 보낸다")
    func createTrip_sendsDatesAndRegion() async throws {
        let client = StubAPI(createTrip: .success(.created(.init(body: .json(detailResponse())))))

        _ = try await makeRepository(client).createTrip(draft(title: "강릉"))

        let body = try #require(await client.recorder.createTripInputs.first.flatMap(createBody))
        #expect(body.startDate == "2026-12-24")
        #expect(body.endDate == "2027-01-02")
        #expect(body.regionCode == "51150")
        #expect(body.title == "강릉")
    }

    @Test("만들기에서 공백뿐인 이름은 nil 로 보낸다")
    func createTrip_blankTitle_sendsNil() async throws {
        let client = StubAPI(createTrip: .success(.created(.init(body: .json(detailResponse())))))

        _ = try await makeRepository(client).createTrip(draft(title: "  "))

        let body = try #require(await client.recorder.createTripInputs.first.flatMap(createBody))
        #expect(body.title == nil)
    }

    @Test("수정은 path 에 여행 식별자를, 본문에 이름과 날짜를 싣는다")
    func updateTrip_sendsPathAndBody() async throws {
        let client = StubAPI(updateTrip: .success(.ok(.init(body: .json(detailResponse())))))
        let revision = TripRevision(title: "", startDate: testDate(2026, 12, 24), endDate: testDate(2026, 12, 25))

        _ = try await makeRepository(client).updateTrip(id: tripID, revision)

        let input = try #require(await client.recorder.updateTripInputs.first)
        guard case let .json(body) = input.body else {
            Issue.record("JSON 본문이 아니다")
            return
        }
        #expect(input.path.tripId == SampleID.trip)
        #expect(body.title == nil)
        #expect(body.endDate == "2026-12-25")
    }

    @Test("삭제와 나가기는 path 에 여행 식별자를 싣는다")
    func deleteAndLeave_sendTripIDPath() async throws {
        let client = StubAPI(deleteTrip: .success(.noContent(.init())), leaveTrip: .success(.noContent(.init())))
        let repository = makeRepository(client)

        try await repository.deleteTrip(id: tripID)
        try await repository.leaveTrip(id: TripID(SampleID.otherTrip))

        #expect(await client.recorder.deleteTripInputs.map(\.path.tripId) == [SampleID.trip])
        #expect(await client.recorder.leaveTripInputs.map(\.path.tripId) == [SampleID.otherTrip])
    }

    // MARK: 실패 매핑

    @Test("만들기 400 은 code 로 나뉜다", arguments: [
        ("INVALID_TRIP_PERIOD", TripError.invalidPeriod),
        ("REGION_NOT_FOUND", .regionNotFound),
        ("BAD_REQUEST", .invalidInput),
        ("SOMETHING_NEW", .unavailable),
    ])
    func createTrip_badRequest_mapsByCode(code: String, expected: TripError) async {
        let repository = makeRepository(StubAPI(createTrip: .success(.badRequest(.init(body: .json(errorBody(code)))))))

        await #expect(throws: expected) {
            try await repository.createTrip(draft(title: nil))
        }
    }

    @Test("수정 403 은 code 로 나뉜다", arguments: [
        ("NOT_TRIP_PLANNER", TripError.notPlanner),
        ("NOT_TRIP_MEMBER", .notFound),
        ("SOMETHING_NEW", .unavailable),
    ])
    func updateTrip_forbidden_mapsByCode(code: String, expected: TripError) async {
        let repository = makeRepository(StubAPI(updateTrip: .success(.forbidden(.init(body: .json(errorBody(code)))))))

        await #expect(throws: expected) {
            try await repository.updateTrip(id: tripID, revision())
        }
    }

    @Test("수정 409 는 alreadyConfirmed 다")
    func updateTrip_conflict_throwsAlreadyConfirmed() async {
        let output = Operations.UpdateTrip.Output.conflict(.init(body: .json(errorBody("TRIP_CONFIRMED"))))
        let repository = makeRepository(StubAPI(updateTrip: .success(output)))

        await #expect(throws: TripError.alreadyConfirmed) {
            try await repository.updateTrip(id: tripID, revision())
        }
    }

    @Test("상세 404 는 notFound 다")
    func fetchTrip_notFound_throwsNotFound() async {
        let output = Operations.GetTrip.Output.notFound(.init(body: .json(errorBody("TRIP_NOT_FOUND"))))
        let repository = makeRepository(StubAPI(getTrip: .success(output)))

        await #expect(throws: TripError.notFound) {
            try await repository.fetchTrip(id: tripID)
        }
    }

    @Test("삭제 403 NOT_TRIP_PLANNER 는 notPlanner 다")
    func deleteTrip_forbiddenNotPlanner_throwsNotPlanner() async {
        let output = Operations.DeleteTrip.Output.forbidden(.init(body: .json(errorBody("NOT_TRIP_PLANNER"))))
        let repository = makeRepository(StubAPI(deleteTrip: .success(output)))

        await #expect(throws: TripError.notPlanner) {
            try await repository.deleteTrip(id: tripID)
        }
    }

    @Test("나가기 403 PLANNER_CANNOT_LEAVE 는 plannerCannotLeave 다")
    func leaveTrip_forbiddenPlanner_throwsPlannerCannotLeave() async {
        let output = Operations.LeaveTrip.Output.forbidden(.init(body: .json(errorBody("PLANNER_CANNOT_LEAVE"))))
        let repository = makeRepository(StubAPI(leaveTrip: .success(output)))

        await #expect(throws: TripError.plannerCannotLeave) {
            try await repository.leaveTrip(id: tripID)
        }
    }

    @Test("목록 401 은 unavailable 이고 보고하지 않는다")
    func fetchMyTrips_unauthorized_throwsUnavailableWithoutReport() async {
        let output = Operations.GetMyTrips.Output.unauthorized(.init(body: .json(errorBody("UNAUTHORIZED"))))
        let repository = makeRepository(StubAPI(getMyTrips: .success(output)))

        await #expect(throws: TripError.unavailable) {
            try await repository.fetchMyTrips()
        }
        #expect(reporter.reported.isEmpty)
    }

    @Test("전송 실패는 operation 을 보고하고 unavailable 이다")
    func fetchMyTrips_transportFailure_reportsAndThrowsUnavailable() async {
        let failure = wrappedByRuntime(URLError(.cannotConnectToHost), operationID: "getMyTrips")
        let repository = makeRepository(StubAPI(getMyTrips: .failure(failure)))

        await #expect(throws: TripError.unavailable) {
            try await repository.fetchMyTrips()
        }
        #expect(reporter.reported.map(\.operationID) == ["getMyTrips"])
    }

    @Test("취소는 unavailable 이지만 보고하지 않는다")
    func fetchMyTrips_cancelled_throwsUnavailableWithoutReport() async {
        let failure = wrappedByRuntime(CancellationError(), operationID: "getMyTrips")
        let repository = makeRepository(StubAPI(getMyTrips: .failure(failure)))

        await #expect(throws: TripError.unavailable) {
            try await repository.fetchMyTrips()
        }
        #expect(reporter.reported.isEmpty)
    }

    // MARK: 도우미

    private func makeRepository(_ client: StubAPI) -> RemoteTripRepository {
        RemoteTripRepository(client: client, reporter: reporter)
    }

    private func summaryResponse(
        id: Int64,
        status: Components.Schemas.TripSummaryResponse.StatusPayload = .collecting,
        ended: Bool,
        startDate: String = "2026-12-24"
    ) -> Components.Schemas.TripSummaryResponse {
        .init(
            endDate: "2026-12-26",
            ended: ended,
            maxMemberCount: 4,
            memberCount: 3,
            region: region,
            startDate: startDate,
            status: status,
            title: "강릉 바다",
            tripId: id
        )
    }

    private func detailResponse(endDate: String = "2026-12-26") -> Components.Schemas.TripDetailResponse {
        .init(
            endDate: endDate,
            inviteCode: "K7Q2MX",
            maxMemberCount: 4,
            members: [
                .init(memberId: 7, nickname: "여행가는구름", profile: .init(icon: .charMomo), role: .planner),
            ],
            myRole: .companion,
            region: region,
            startDate: "2026-12-24",
            status: .collecting,
            title: "강릉 바다",
            tripId: SampleID.trip
        )
    }

    private func draft(title: String?) -> TripDraft {
        TripDraft(title: title, regionCode: "51150", startDate: testDate(2026, 12, 24), endDate: testDate(2027, 1, 2))
    }

    private func revision() -> TripRevision {
        TripRevision(title: "강릉", startDate: testDate(2026, 12, 24), endDate: testDate(2026, 12, 26))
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

/// 목록 인원 변환. 본문이 길어 확장으로 나눈다.
extension RemoteTripRepositoryTests {
    @Test("요약의 멤버 수와 최대 인원을 변환한다")
    func fetchMyTrips_ok_mapsMemberCounts() async throws {
        let repository = makeRepository(StubAPI(getMyTrips: .success(.ok(.init(body: .json(
            .init(trips: [summaryResponse(id: 1, ended: false)])
        ))))))

        let summary = try #require(try await repository.fetchMyTrips().first)

        #expect(summary.memberCount == 3)
        #expect(summary.maxMemberCount == 4)
    }
}

private enum SampleID {
    static let trip: Int64 = 101
    static let otherTrip: Int64 = 102
}

/// 테스트 날짜 리터럴. 틀린 날짜는 테스트 코드의 오류다.
private func testDate(_ year: Int, _ month: Int, _ day: Int) -> LocalDate {
    guard let date = LocalDate(year: year, month: month, day: day) else {
        preconditionFailure("테스트 날짜가 틀렸다: \(year)-\(month)-\(day)")
    }
    return date
}

private func createBody(_ input: Operations.CreateTrip.Input) -> Components.Schemas.TripCreateRequest? {
    guard case let .json(body) = input.body else {
        return nil
    }
    return body
}
