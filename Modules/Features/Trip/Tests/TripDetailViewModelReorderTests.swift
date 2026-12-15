//
//  TripDetailViewModelReorderTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

/// 상세의 일정 순서 바꾸기(결정 D6, D8, D10).
@MainActor
@Suite("TripDetailViewModel 일정 순서")
struct TripDetailViewModelReorderTests {
    private let id = TripID(TripFixtureValue.trip)
    private let first = ScheduleItemID(TripFixtureValue.scheduleItem)
    private let second = ScheduleItemID(TripFixtureValue.secondScheduleItem)
    private let third = ScheduleItemID(TripFixtureValue.secondScheduleItem + 1)
    /// 강릉 여행(3일)에 없는 DAY.
    private static let missingDay = 9

    @Test
    func startReorder_요청중_새순서가곧바로보인다() async throws {
        let schedules = StubScheduleRepository()
        let viewModel = try await loadedViewModel(schedules)
        await schedules.holdNextWrite()

        let task = viewModel.startReorder(day: 1, itemIDs: [second, first])

        #expect(firstDayOrder(viewModel) == [second, first])
        #expect(viewModel.isReorderingSchedule)
        // 쓰기가 붙잡힌 뒤에 놓아야 Task 가 끝난다.
        await schedules.waitForCalls(count: 2)
        await schedules.releaseHeldWrites()
        await task?.value
    }

    @Test
    func startReorder_성공_요청에새순서를보낸다() async throws {
        let schedules = StubScheduleRepository()
        let viewModel = try await loadedViewModel(schedules)

        await viewModel.startReorder(day: 1, itemIDs: [second, first])?.value

        #expect(await schedules.calls.last == .reorderScheduleItems(id, day: 1, [second, first]))
        #expect(!viewModel.isReorderingSchedule)
    }

    @Test
    func startReorder_실패_failure를올린다() async throws {
        let schedules = StubScheduleRepository(reorderScheduleItemsResult: .failure(.scheduleOrderMismatch))
        let viewModel = try await loadedViewModel(schedules)

        await viewModel.startReorder(day: 1, itemIDs: [second, first])?.value

        #expect(viewModel.failure == .scheduleOrderMismatch)
        #expect(!viewModel.isReorderingSchedule)
    }

    @Test
    func startReorder_실패_다시읽기전에이전순서로되돌린다() async throws {
        let schedules = StubScheduleRepository(reorderScheduleItemsResult: .failure(.unavailable))
        let viewModel = try await loadedViewModel(schedules)
        // 되돌림 뒤의 다시 읽기를 붙잡아, 읽은 값이 아니라 되돌린 값이 보이는지 확인한다.
        await schedules.holdNextFetch()

        let task = viewModel.startReorder(day: 1, itemIDs: [second, first])
        await schedules.waitForCalls(count: 3)

        #expect(firstDayOrder(viewModel) == [first, second])
        await schedules.releaseHeldFetches()
        await task?.value
    }

    @Test
    func startReorder_실패_다시읽는다() async throws {
        let schedules = StubScheduleRepository(reorderScheduleItemsResult: .failure(.unavailable))
        let viewModel = try await loadedViewModel(schedules)

        await viewModel.startReorder(day: 1, itemIDs: [second, first])?.value

        #expect(await schedules.calls == [
            .fetchSchedule(id),
            .reorderScheduleItems(id, day: 1, [second, first]),
            .fetchSchedule(id),
        ])
    }

    @Test
    func startReorder_실패_그사이항목이바뀌었으면되돌리지않는다() async throws {
        let schedules = StubScheduleRepository(reorderScheduleItemsResult: .failure(.unavailable))
        let viewModel = try await loadedViewModel(schedules)
        await schedules.holdNextWrite()
        let task = viewModel.startReorder(day: 1, itemIDs: [second, first])
        await schedules.waitForCalls(count: 2)
        // 저장 중에 다시 읽어 그날 항목이 셋이 된다.
        await schedules.setFetchScheduleResult(.success(threeItemSchedule()))
        await viewModel.refresh()
        // 실패 뒤의 다시 읽기를 붙잡아, 되돌림이 최신 값을 덮지 않았는지 본다.
        await schedules.holdNextFetch()

        await schedules.releaseHeldWrites()
        await schedules.waitForCalls(count: 4)

        #expect(firstDayOrder(viewModel) == [third, first, second])
        await schedules.releaseHeldFetches()
        await task?.value
    }

    @Test
    func startReorder_진행중_두번째요청은nil이고보내지않는다() async throws {
        let schedules = StubScheduleRepository()
        let viewModel = try await loadedViewModel(schedules)
        await schedules.holdNextWrite()
        let task = viewModel.startReorder(day: 1, itemIDs: [second, first])
        await schedules.waitForCalls(count: 2)

        let secondTask = viewModel.startReorder(day: 1, itemIDs: [first, second])

        #expect(secondTask == nil)
        await schedules.releaseHeldWrites()
        await task?.value
        #expect(await schedules.calls.count == 2)
    }

    @Test
    func startReorder_순서가같음_보내지않는다() async throws {
        let schedules = StubScheduleRepository()
        let viewModel = try await loadedViewModel(schedules)

        let task = viewModel.startReorder(day: 1, itemIDs: [first, second])

        #expect(task == nil)
        #expect(await schedules.calls == [.fetchSchedule(id)])
    }

    @Test
    func startReorder_항목집합이다름_보내지않는다() async throws {
        let schedules = StubScheduleRepository()
        let viewModel = try await loadedViewModel(schedules)

        let task = viewModel.startReorder(day: 1, itemIDs: [second])

        #expect(task == nil)
        #expect(firstDayOrder(viewModel) == [first, second])
    }

    @Test
    func moveScheduleItem_위로_한칸앞으로옮긴순서를보낸다() async throws {
        let schedules = StubScheduleRepository()
        let viewModel = try await loadedViewModel(schedules)

        await viewModel.moveScheduleItem(day: 1, itemID: second, by: -1)?.value

        #expect(await schedules.calls.last == .reorderScheduleItems(id, day: 1, [second, first]))
    }

    @Test
    func moveScheduleItem_첫행을위로_보내지않는다() async throws {
        let schedules = StubScheduleRepository()
        let viewModel = try await loadedViewModel(schedules)

        let task = viewModel.moveScheduleItem(day: 1, itemID: first, by: -1)

        #expect(task == nil)
        #expect(await schedules.calls == [.fetchSchedule(id)])
    }

    @Test
    func moveScheduleItem_마지막행을아래로_보내지않는다() async throws {
        let schedules = StubScheduleRepository()
        let viewModel = try await loadedViewModel(schedules)

        let task = viewModel.moveScheduleItem(day: 1, itemID: second, by: 1)

        #expect(task == nil)
        #expect(await schedules.calls == [.fetchSchedule(id)])
    }

    @Test
    func moveScheduleItem_그날에없는항목_보내지않는다() async throws {
        let schedules = StubScheduleRepository()
        let viewModel = try await loadedViewModel(schedules)

        let task = viewModel.moveScheduleItem(day: 1, itemID: third, by: -1)

        #expect(task == nil)
        #expect(await schedules.calls == [.fetchSchedule(id)])
    }

    @Test
    func startReorder_없는날_보내지않는다() async throws {
        let schedules = StubScheduleRepository()
        let viewModel = try await loadedViewModel(schedules)

        let task = viewModel.startReorder(day: Self.missingDay, itemIDs: [second, first])

        #expect(task == nil)
        #expect(await schedules.calls == [.fetchSchedule(id)])
    }

    @Test
    func reorderingPlaces_다른날은그대로다() throws {
        let other = place(ScheduleItemID(TripFixtureValue.scheduleItem + 10))
        let state = TripDetailViewState.sample.withScheduleDays([
            day(1, places: [place(first), place(second)]),
            day(2, places: [other]),
        ])

        let reordered = try #require(state.reorderingPlaces(day: 1, to: [second, first]))

        #expect(reordered.scheduleDays.last == state.scheduleDays.last)
    }

    // MARK: 도우미

    private func loadedViewModel(_ schedules: StubScheduleRepository) async throws -> TripDetailViewModel {
        let viewModel = TripDetailViewModel(
            id: id,
            tripRepository: StubTripRepository(),
            candidateRepository: StubCandidateRepository(),
            scheduleRepository: schedules,
            calendar: TripCalendar.seoul,
            today: { .fixture(2026, 12, 9) },
            onClosed: {}
        )
        await viewModel.load()
        try #require(firstDayOrder(viewModel) == [first, second])
        return viewModel
    }

    /// 1일차에 셋째 항목이 맨 앞에 더해진 일정. 나머지 날은 표본과 같다.
    private func threeItemSchedule() -> TripSchedule {
        let fixture = TripSchedule.fixture()
        guard let firstDay = fixture.days.first else { return fixture }
        let added = ScheduleItem.fixture(
            id: third,
            candidateID: PlaceCandidateID(TripFixtureValue.secondCandidate + 1),
            name: "경포해변",
            address: nil
        )
        let day = ScheduleDay(day: firstDay.day, date: firstDay.date, items: [added] + firstDay.items)
        return TripSchedule(days: [day] + fixture.days.dropFirst())
    }

    private func firstDayOrder(_ viewModel: TripDetailViewModel) -> [ScheduleItemID]? {
        guard case let .loaded(state, _) = viewModel.state else { return nil }
        return state.scheduleDays.first?.places.map(\.id)
    }

    private func day(_ number: Int, places: [TripSchedulePlace]) -> TripScheduleDay {
        TripScheduleDay(id: number, title: "\(number)일차", dateText: "", places: places)
    }

    private func place(_ itemID: ScheduleItemID) -> TripSchedulePlace {
        TripSchedulePlace(id: itemID, name: "장소 \(itemID.rawValue)", address: nil)
    }
}

private extension TripDetailViewState {
    func withScheduleDays(_ days: [TripScheduleDay]) -> TripDetailViewState {
        TripDetailViewState(
            id: id,
            title: title,
            regionSummary: regionSummary,
            region: region,
            dateRange: dateRange,
            status: status,
            periodSummary: periodSummary,
            candidates: candidates,
            scheduleDays: days,
            members: members,
            capacity: capacity,
            isPlanner: isPlanner
        )
    }
}
