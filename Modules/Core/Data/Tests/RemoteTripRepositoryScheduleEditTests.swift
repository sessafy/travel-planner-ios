//
//  RemoteTripRepositoryScheduleEditTests.swift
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

/// 일정 순서 바꾸기·빼기. 읽기·추가·확정은 `RemoteTripRepositoryScheduleTests` 에 있다.
@Suite("RemoteTripRepository 일정 순서·빼기")
struct RemoteTripRepositoryScheduleEditTests {
    private typealias Fixture = CandidateResponseFixture

    private let reporter = SpyDiagnosticReporter()
    private let tripID = TripID(CandidateSampleID.trip)

    // MARK: 순서 바꾸기

    @Test("순서 바꾸기 요청은 DAY 를 경로로, 항목 id 를 받은 순서대로 본문으로 보낸다")
    func reorderScheduleItems_request_sendsDayAndOrderedIDs() async throws {
        let client = StubAPI(reorderScheduleItems: .success(.ok(.init(body: .json(dayResponse())))))
        let repository = makeRepository(client)
        let ids = [ScheduleItemID(SampleID.secondItem), ScheduleItemID(SampleID.item)]

        _ = try await repository.reorderScheduleItems(tripID: tripID, day: SampleDay.second, itemIDs: ids)

        let input = try #require(await client.recorder.reorderScheduleItemsInputs.first)
        let body = switch input.body {
        case let .json(body):
            body
        }
        #expect(input.path.day == Int32(SampleDay.second) && input.path.tripId == CandidateSampleID.trip)
        #expect(body.scheduleItemIds == [SampleID.secondItem, SampleID.item])
    }

    @Test("순서 바꾸기 200 은 바뀐 그날을 돌려주고 scheduleChanged 를 보낸다")
    func reorderScheduleItems_ok_returnsDayAndSendsChange() async throws {
        let client = StubAPI(reorderScheduleItems: .success(.ok(.init(body: .json(dayResponse())))))
        let repository = makeRepository(client)
        var changes = await repository.tripChanges().makeAsyncIterator()

        let day = try await repository.reorderScheduleItems(
            tripID: tripID,
            day: 1,
            itemIDs: [ScheduleItemID(SampleID.item), ScheduleItemID(SampleID.secondItem)]
        )

        #expect(day.day == 1)
        #expect(day.items.map(\.id) == [ScheduleItemID(SampleID.item), ScheduleItemID(SampleID.secondItem)])
        #expect(await changes.next() == .scheduleChanged(tripID))
    }

    @Test("순서 바꾸기 실패는 code 로 나눈다", arguments: [
        (
            Operations.ReorderScheduleItems.Output.badRequest(.init(body: .json(Fixture.errorBody("SCHEDULE_ORDER_MISMATCH")))),
            TripError.scheduleOrderMismatch
        ),
        (.badRequest(.init(body: .json(Fixture.errorBody("INVALID_SCHEDULE_DAY")))), .invalidScheduleDay),
        (.badRequest(.init(body: .json(Fixture.errorBody("BAD_REQUEST")))), .invalidInput),
        (.forbidden(.init(body: .json(Fixture.errorBody("NOT_TRIP_PLANNER")))), .notPlanner),
        (.forbidden(.init(body: .json(Fixture.errorBody("NOT_TRIP_MEMBER")))), .notFound),
        (.notFound(.init(body: .json(Fixture.errorBody("TRIP_NOT_FOUND")))), .notFound),
        (.conflict(.init(body: .json(Fixture.errorBody("TRIP_CONFIRMED")))), .alreadyConfirmed),
    ])
    func reorderScheduleItems_failure_mapsByCode(
        output: Operations.ReorderScheduleItems.Output,
        expected: TripError
    ) async {
        let repository = makeRepository(StubAPI(reorderScheduleItems: .success(output)))

        await #expect(throws: expected) {
            try await repository.reorderScheduleItems(
                tripID: tripID,
                day: 1,
                itemIDs: [ScheduleItemID(SampleID.item)]
            )
        }
    }

    // MARK: 일정에서 빼기

    @Test("빼기 요청은 여행 id 와 항목 id 를 경로로 보낸다")
    func removeScheduleItem_request_sendsPath() async throws {
        let client = StubAPI(removeScheduleItem: .success(.noContent(.init())))
        let repository = makeRepository(client)

        try await repository.removeScheduleItem(tripID: tripID, itemID: ScheduleItemID(SampleID.item))

        let input = try #require(await client.recorder.removeScheduleItemInputs.first)
        #expect(input.path.tripId == CandidateSampleID.trip && input.path.scheduleItemId == SampleID.item)
    }

    @Test("빼기 204 는 scheduleChanged 를 보낸다")
    func removeScheduleItem_noContent_sendsChange() async throws {
        let repository = makeRepository(StubAPI(removeScheduleItem: .success(.noContent(.init()))))
        var changes = await repository.tripChanges().makeAsyncIterator()

        try await repository.removeScheduleItem(tripID: tripID, itemID: ScheduleItemID(SampleID.item))

        #expect(await changes.next() == .scheduleChanged(tripID))
    }

    @Test("빼기 실패는 code 로 나눈다", arguments: [
        (
            Operations.RemoveScheduleItem.Output.notFound(.init(body: .json(Fixture.errorBody("SCHEDULE_ITEM_NOT_FOUND")))),
            TripError.scheduleItemNotFound
        ),
        (.notFound(.init(body: .json(Fixture.errorBody("TRIP_NOT_FOUND")))), .notFound),
        (.forbidden(.init(body: .json(Fixture.errorBody("NOT_TRIP_PLANNER")))), .notPlanner),
        (.conflict(.init(body: .json(Fixture.errorBody("TRIP_CONFIRMED")))), .alreadyConfirmed),
    ])
    func removeScheduleItem_failure_mapsByCode(
        output: Operations.RemoveScheduleItem.Output,
        expected: TripError
    ) async {
        let repository = makeRepository(StubAPI(removeScheduleItem: .success(output)))

        await #expect(throws: expected) {
            try await repository.removeScheduleItem(tripID: tripID, itemID: ScheduleItemID(SampleID.item))
        }
    }

    @Test("실패한 순서 바꾸기와 빼기는 알림을 보내지 않는다")
    func reorderAndRemove_failure_sendNoChange() async throws {
        let mismatch = Fixture.errorBody("SCHEDULE_ORDER_MISMATCH")
        let client = StubAPI(
            leaveTrip: .success(.noContent(.init())),
            reorderScheduleItems: .success(.badRequest(.init(body: .json(mismatch)))),
            removeScheduleItem: .success(.forbidden(.init(body: .json(Fixture.errorBody("NOT_TRIP_PLANNER")))))
        )
        let repository = makeRepository(client)
        var changes = await repository.tripChanges().makeAsyncIterator()

        _ = try? await repository.reorderScheduleItems(tripID: tripID, day: 1, itemIDs: [ScheduleItemID(SampleID.item)])
        try? await repository.removeScheduleItem(tripID: tripID, itemID: ScheduleItemID(SampleID.item))
        // 뒤따르는 변경 하나로 "앞의 호출은 보내지 않았다" 를 확인한다.
        try await repository.leaveTrip(id: tripID)

        #expect(await changes.next() == .left(tripID))
    }

    @Test("빼기 404 TRIP_NOT_FOUND 는 항목이 아니라 여행이 없는 것이라 scheduleChanged 를 보내지 않는다")
    func removeScheduleItem_tripNotFound_sendsNoChange() async throws {
        let client = StubAPI(
            leaveTrip: .success(.noContent(.init())),
            removeScheduleItem: .success(.notFound(.init(body: .json(Fixture.errorBody("TRIP_NOT_FOUND")))))
        )
        let repository = makeRepository(client)
        var changes = await repository.tripChanges().makeAsyncIterator()

        try? await repository.removeScheduleItem(tripID: tripID, itemID: ScheduleItemID(SampleID.item))
        // 뒤따르는 변경 하나로 "앞의 호출은 보내지 않았다" 를 확인한다.
        try await repository.leaveTrip(id: tripID)

        #expect(await changes.next() == .left(tripID))
    }

    @Test("빼기 404 SCHEDULE_ITEM_NOT_FOUND 는 이미 빠진 항목이라 scheduleChanged 를 보내 다시 읽게 한다")
    func removeScheduleItem_itemNotFound_sendsChange() async {
        let body = Fixture.errorBody("SCHEDULE_ITEM_NOT_FOUND")
        let repository = makeRepository(StubAPI(removeScheduleItem: .success(.notFound(.init(body: .json(body))))))
        var changes = await repository.tripChanges().makeAsyncIterator()

        try? await repository.removeScheduleItem(tripID: tripID, itemID: ScheduleItemID(SampleID.item))

        #expect(await changes.next() == .scheduleChanged(tripID))
    }

    @Test("Int32 를 넘는 DAY 의 순서 바꾸기는 요청 없이 invalidScheduleDay 를 던진다")
    func reorderScheduleItems_dayOverflowsInt32_throwsInvalidDayWithoutRequest() async {
        let client = StubAPI(reorderScheduleItems: .success(.ok(.init(body: .json(dayResponse())))))
        let repository = makeRepository(client)

        await #expect(throws: TripError.invalidScheduleDay) {
            try await repository.reorderScheduleItems(
                tripID: tripID,
                day: Int(Int32.max) + 1,
                itemIDs: [ScheduleItemID(SampleID.item)]
            )
        }
        #expect(await client.recorder.reorderScheduleItemsInputs.isEmpty)
    }

    @Test("순서 바꾸기의 전송 실패는 보고하고 unavailable 이다")
    func reorderScheduleItems_transportFailure_reportsAndThrowsUnavailable() async {
        let failure = Fixture.wrappedByRuntime(URLError(.cannotConnectToHost), operationID: "reorderScheduleItems")
        let repository = makeRepository(StubAPI(reorderScheduleItems: .failure(failure)))

        await #expect(throws: TripError.unavailable) {
            try await repository.reorderScheduleItems(tripID: tripID, day: 1, itemIDs: [ScheduleItemID(SampleID.item)])
        }
        #expect(reporter.reported.map(\.operationID) == ["reorderScheduleItems"])
    }

    @Test("빼기의 전송 실패는 보고하고 unavailable 이다")
    func removeScheduleItem_transportFailure_reportsAndThrowsUnavailable() async {
        let failure = Fixture.wrappedByRuntime(URLError(.cannotConnectToHost), operationID: "removeScheduleItem")
        let repository = makeRepository(StubAPI(removeScheduleItem: .failure(failure)))

        await #expect(throws: TripError.unavailable) {
            try await repository.removeScheduleItem(tripID: tripID, itemID: ScheduleItemID(SampleID.item))
        }
        #expect(reporter.reported.map(\.operationID) == ["removeScheduleItem"])
    }

    // MARK: 표본

    private func makeRepository(_ client: StubAPI) -> RemoteTripRepository {
        RemoteTripRepository(client: client, reporter: reporter)
    }

    /// 1일차 장소 둘(둘째는 주소 없음).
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
}

private enum SampleID {
    static let secondCandidate: Int64 = 302
    static let item: Int64 = 401
    static let secondItem: Int64 = 402
}

private enum SampleDay {
    static let second = 2
}
