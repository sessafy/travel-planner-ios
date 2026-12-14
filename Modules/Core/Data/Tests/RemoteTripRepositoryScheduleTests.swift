//
//  RemoteTripRepositoryScheduleTests.swift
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

@Suite("RemoteTripRepository 일정·확정")
struct RemoteTripRepositoryScheduleTests {
    private typealias Fixture = CandidateResponseFixture

    private let reporter = SpyDiagnosticReporter()
    private let tripID = TripID(CandidateSampleID.trip)

    // MARK: 일정 읽기

    @Test("일정 200 을 빈 날까지 도메인 일정으로 변환한다")
    func fetchSchedule_ok_mapsDaysIncludingEmpty() async throws {
        let repository = makeRepository(StubAPI(getSchedule: .success(.ok(.init(body: .json(scheduleResponse()))))))

        let schedule = try await repository.fetchSchedule(tripID: tripID)

        #expect(try schedule == expectedSchedule())
    }

    @Test("일정 날짜를 읽지 못하면 unavailable 이다")
    func fetchSchedule_invalidDate_throwsUnavailable() async {
        let response = Components.Schemas.ScheduleResponse(days: [.init(date: "2026-13-01", day: 1, items: [])])
        let repository = makeRepository(StubAPI(getSchedule: .success(.ok(.init(body: .json(response))))))

        await #expect(throws: TripError.unavailable) {
            try await repository.fetchSchedule(tripID: tripID)
        }
    }

    @Test("일정 404 는 notFound 다")
    func fetchSchedule_notFound_throwsNotFound() async {
        let output = Operations.GetSchedule.Output.notFound(.init(body: .json(Fixture.errorBody("TRIP_NOT_FOUND"))))
        let repository = makeRepository(StubAPI(getSchedule: .success(output)))

        await #expect(throws: TripError.notFound) {
            try await repository.fetchSchedule(tripID: tripID)
        }
    }

    @Test("일정의 문서에 없는 403 은 unavailable 이고 보고하지 않는다")
    func fetchSchedule_undocumented_throwsUnavailableWithoutReport() async {
        let output = Operations.GetSchedule.Output.undocumented(
            statusCode: CandidateStatusCode.forbidden,
            UndocumentedPayload()
        )
        let repository = makeRepository(StubAPI(getSchedule: .success(output)))

        await #expect(throws: TripError.unavailable) {
            try await repository.fetchSchedule(tripID: tripID)
        }
        #expect(reporter.reported.isEmpty)
    }

    @Test("일정 읽기의 전송 실패는 보고하고 unavailable 이다")
    func fetchSchedule_transportFailure_reportsAndThrowsUnavailable() async {
        let failure = Fixture.wrappedByRuntime(URLError(.cannotConnectToHost), operationID: "getSchedule")
        let repository = makeRepository(StubAPI(getSchedule: .failure(failure)))

        await #expect(throws: TripError.unavailable) {
            try await repository.fetchSchedule(tripID: tripID)
        }
        #expect(reporter.reported.map(\.operationID) == ["getSchedule"])
    }

    // MARK: 일정 추가

    @Test("추가 요청은 DAY 를 경로로, 후보 id 를 고른 순서대로 본문으로 보낸다")
    func addScheduleItems_request_sendsDayAndOrderedIDs() async throws {
        let client = StubAPI(addScheduleItems: .success(.ok(.init(body: .json(dayResponse())))))
        let repository = makeRepository(client)
        let ids = [PlaceCandidateID(SampleID.secondCandidate), PlaceCandidateID(CandidateSampleID.candidate)]

        _ = try await repository.addScheduleItems(tripID: tripID, day: SampleDay.second, candidateIDs: ids)

        let input = try #require(await client.recorder.addScheduleItemsInputs.first)
        let body = switch input.body {
        case let .json(body):
            body
        }
        #expect(input.path.day == Int32(SampleDay.second) && input.path.tripId == CandidateSampleID.trip)
        #expect(body.candidateIds == [SampleID.secondCandidate, CandidateSampleID.candidate])
    }

    @Test("Int32 를 넘는 DAY 는 잘라 보내지 않고 요청 없이 invalidScheduleDay 를 던진다")
    func addScheduleItems_dayOverflowsInt32_throwsInvalidDayWithoutRequest() async {
        let client = StubAPI(addScheduleItems: .success(.ok(.init(body: .json(dayResponse())))))
        let repository = makeRepository(client)

        await #expect(throws: TripError.invalidScheduleDay) {
            try await repository.addScheduleItems(
                tripID: tripID,
                day: Int(Int32.max) + 1,
                candidateIDs: [PlaceCandidateID(CandidateSampleID.candidate)]
            )
        }
        #expect(await client.recorder.addScheduleItemsInputs.isEmpty)
    }

    @Test("추가 200 은 바뀐 그날을 돌려주고 scheduleChanged 를 보낸다")
    func addScheduleItems_ok_returnsDayAndSendsChange() async throws {
        let repository = makeRepository(StubAPI(addScheduleItems: .success(.ok(.init(body: .json(dayResponse()))))))
        var changes = await repository.tripChanges().makeAsyncIterator()

        let day = try await repository.addScheduleItems(
            tripID: tripID,
            day: 1,
            candidateIDs: [PlaceCandidateID(CandidateSampleID.candidate)]
        )

        #expect(try day == expectedSchedule().days.first)
        #expect(await changes.next() == .scheduleChanged(tripID))
    }

    @Test("추가 실패는 code 로 나눈다", arguments: [
        (Operations.AddScheduleItems.Output.badRequest(.init(body: .json(Fixture.errorBody("INVALID_SCHEDULE_DAY")))), TripError.invalidScheduleDay),
        (.badRequest(.init(body: .json(Fixture.errorBody("BAD_REQUEST")))), .invalidInput),
        (.forbidden(.init(body: .json(Fixture.errorBody("NOT_TRIP_PLANNER")))), .notPlanner),
        (.forbidden(.init(body: .json(Fixture.errorBody("NOT_TRIP_MEMBER")))), .notFound),
        (.notFound(.init(body: .json(Fixture.errorBody("CANDIDATE_NOT_FOUND")))), .candidateNotFound),
        (.notFound(.init(body: .json(Fixture.errorBody("TRIP_NOT_FOUND")))), .notFound),
        (.conflict(.init(body: .json(Fixture.errorBody("TRIP_CONFIRMED")))), .alreadyConfirmed),
    ])
    func addScheduleItems_failure_mapsByCode(output: Operations.AddScheduleItems.Output, expected: TripError) async {
        let repository = makeRepository(StubAPI(addScheduleItems: .success(output)))

        await #expect(throws: expected) {
            try await repository.addScheduleItems(
                tripID: tripID,
                day: 1,
                candidateIDs: [PlaceCandidateID(CandidateSampleID.candidate)]
            )
        }
    }

    // MARK: 확정·확정 취소

    @Test("확정 200 은 확정된 여행을 돌려주고 updated 를 보낸다")
    func confirmTrip_ok_returnsConfirmedAndSendsUpdated() async throws {
        let client = StubAPI(confirmTrip: .success(.ok(.init(body: .json(detailResponse(status: .confirmed))))))
        let repository = makeRepository(client)
        var changes = await repository.tripChanges().makeAsyncIterator()

        let detail = try await repository.confirmTrip(tripID: tripID)

        #expect(detail.phase == .confirmed)
        #expect(await changes.next() == .updated(tripID))
    }

    @Test("확정 취소 200 은 의견 받는 중 여행을 돌려주고 updated 를 보낸다")
    func cancelConfirmation_ok_returnsCollectingAndSendsUpdated() async throws {
        let client = StubAPI(cancelConfirmation: .success(.ok(.init(body: .json(detailResponse(status: .collecting))))))
        let repository = makeRepository(client)
        var changes = await repository.tripChanges().makeAsyncIterator()

        let detail = try await repository.cancelConfirmation(tripID: tripID)

        #expect(detail.phase == .collecting)
        #expect(await changes.next() == .updated(tripID))
    }

    @Test("확정 409 는 code 로 나눈다", arguments: [
        ("SCHEDULE_EMPTY", TripError.scheduleEmpty),
        ("NOT_ENOUGH_MEMBERS", .notEnoughMembers),
        ("TRIP_CONFIRMED", .alreadyConfirmed),
        ("UNKNOWN_CODE", .unavailable),
    ])
    func confirmTrip_conflict_mapsByCode(code: String, expected: TripError) async {
        let output = Operations.ConfirmTrip.Output.conflict(.init(body: .json(Fixture.errorBody(code))))
        let repository = makeRepository(StubAPI(confirmTrip: .success(output)))

        await #expect(throws: expected) {
            try await repository.confirmTrip(tripID: tripID)
        }
    }

    @Test("확정 403 NOT_TRIP_PLANNER 는 notPlanner 다")
    func confirmTrip_forbidden_throwsNotPlanner() async {
        let output = Operations.ConfirmTrip.Output.forbidden(.init(body: .json(Fixture.errorBody("NOT_TRIP_PLANNER"))))
        let repository = makeRepository(StubAPI(confirmTrip: .success(output)))

        await #expect(throws: TripError.notPlanner) {
            try await repository.confirmTrip(tripID: tripID)
        }
    }

    @Test("확정 취소 409 TRIP_NOT_CONFIRMED 는 notConfirmed 다")
    func cancelConfirmation_conflict_throwsNotConfirmed() async {
        let body = Fixture.errorBody("TRIP_NOT_CONFIRMED")
        let output = Operations.CancelConfirmation.Output.conflict(.init(body: .json(body)))
        let repository = makeRepository(StubAPI(cancelConfirmation: .success(output)))

        await #expect(throws: TripError.notConfirmed) {
            try await repository.cancelConfirmation(tripID: tripID)
        }
    }

    @Test("확정 취소 404 는 notFound 다")
    func cancelConfirmation_notFound_throwsNotFound() async {
        let body = Fixture.errorBody("TRIP_NOT_FOUND")
        let output = Operations.CancelConfirmation.Output.notFound(.init(body: .json(body)))
        let repository = makeRepository(StubAPI(cancelConfirmation: .success(output)))

        await #expect(throws: TripError.notFound) {
            try await repository.cancelConfirmation(tripID: tripID)
        }
    }

    @Test("확정의 전송 실패는 보고하고 unavailable 이다")
    func confirmTrip_transportFailure_reportsAndThrowsUnavailable() async {
        let failure = Fixture.wrappedByRuntime(URLError(.cannotConnectToHost), operationID: "confirmTrip")
        let repository = makeRepository(StubAPI(confirmTrip: .failure(failure)))

        await #expect(throws: TripError.unavailable) {
            try await repository.confirmTrip(tripID: tripID)
        }
        #expect(reporter.reported.map(\.operationID) == ["confirmTrip"])
    }

    // MARK: 알림

    @Test("실패한 변경과 읽기는 알림을 보내지 않는다")
    func failuresAndReads_sendNoChange() async throws {
        let client = StubAPI(
            leaveTrip: .success(.noContent(.init())),
            getSchedule: .success(.ok(.init(body: .json(scheduleResponse())))),
            addScheduleItems: .success(.conflict(.init(body: .json(Fixture.errorBody("TRIP_CONFIRMED"))))),
            confirmTrip: .success(.conflict(.init(body: .json(Fixture.errorBody("SCHEDULE_EMPTY"))))),
            cancelConfirmation: .success(.conflict(.init(body: .json(Fixture.errorBody("TRIP_NOT_CONFIRMED")))))
        )
        let repository = makeRepository(client)
        var changes = await repository.tripChanges().makeAsyncIterator()

        _ = try await repository.fetchSchedule(tripID: tripID)
        _ = try? await repository.addScheduleItems(tripID: tripID, day: 1, candidateIDs: [])
        _ = try? await repository.confirmTrip(tripID: tripID)
        _ = try? await repository.cancelConfirmation(tripID: tripID)
        // 뒤따르는 변경 하나로 "앞의 호출은 보내지 않았다" 를 확인한다.
        try await repository.leaveTrip(id: tripID)

        #expect(await changes.next() == .left(tripID))
    }

    // MARK: 표본

    private func makeRepository(_ client: StubAPI) -> RemoteTripRepository {
        RemoteTripRepository(client: client, reporter: reporter)
    }

    /// 1일차 장소 둘(둘째는 주소 없음), 2일차 비었음.
    private func scheduleResponse() -> Components.Schemas.ScheduleResponse {
        .init(days: [
            dayResponse(),
            .init(date: "2026-12-28", day: Int32(SampleDay.second), items: []),
        ])
    }

    private func dayResponse() -> Components.Schemas.ScheduleDayResponse {
        .init(date: "2026-12-27", day: 1, items: [
            .init(
                address: "강원 강릉시 금성로 21",
                candidateId: CandidateSampleID.candidate,
                name: "강릉 중앙시장",
                scheduleItemId: SampleID.item
            ),
            .init(
                address: nil,
                candidateId: SampleID.secondCandidate,
                name: "안목해변",
                scheduleItemId: SampleID.secondItem
            ),
        ])
    }

    private func expectedSchedule() throws -> TripSchedule {
        let first = try #require(LocalDate(year: 2026, month: 12, day: 27))
        let second = try #require(LocalDate(year: 2026, month: 12, day: 28))
        return TripSchedule(days: [
            ScheduleDay(day: 1, date: first, items: [
                ScheduleItem(
                    id: ScheduleItemID(SampleID.item),
                    candidateID: PlaceCandidateID(CandidateSampleID.candidate),
                    name: "강릉 중앙시장",
                    address: "강원 강릉시 금성로 21"
                ),
                ScheduleItem(
                    id: ScheduleItemID(SampleID.secondItem),
                    candidateID: PlaceCandidateID(SampleID.secondCandidate),
                    name: "안목해변",
                    address: nil
                ),
            ]),
            ScheduleDay(day: SampleDay.second, date: second, items: []),
        ])
    }

    private func detailResponse(
        status: Components.Schemas.TripDetailResponse.StatusPayload
    ) -> Components.Schemas.TripDetailResponse {
        .init(
            endDate: "2026-12-29",
            inviteCode: "K7Q2MX",
            maxMemberCount: 4,
            members: [],
            myRole: .planner,
            region: .init(code: "51150", fullName: "강원 강릉", name: "강릉"),
            startDate: "2026-12-27",
            status: status,
            title: "강릉 바다",
            tripId: CandidateSampleID.trip
        )
    }
}

private enum SampleID {
    static let secondCandidate: Int64 = 302
    static let item: Int64 = 401
    static let secondItem: Int64 = 402
}

private enum SampleDay {
    static let second = 2
}
