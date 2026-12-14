//
//  TripDetailViewModelScheduleTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

/// 상세의 일정 읽기(결정 S4).
@MainActor
@Suite("TripDetailViewModel 일정")
struct TripDetailViewModelScheduleTests {
    private let id = TripID(TripFixtureValue.trip)

    @Test
    func load_네읽기성공_일정을그린다() async throws {
        let viewModel = makeViewModel(StubTripRepository(), StubScheduleRepository())

        await viewModel.load()

        let state = try #require(loadedState(viewModel))
        #expect(state.scheduleDays.map(\.places.count) == [2, 0, 0])
    }

    @Test
    func load_일정읽기실패_failed() async {
        let schedules = StubScheduleRepository(fetchScheduleResult: .failure(.unavailable))
        let viewModel = makeViewModel(StubTripRepository(), schedules)

        await viewModel.load()

        #expect(viewModel.state == .failed(.unavailable))
    }

    @Test
    func load_이여행의일정을읽는다() async {
        let schedules = StubScheduleRepository()
        let viewModel = makeViewModel(StubTripRepository(), schedules)

        await viewModel.load()

        #expect(await schedules.calls == [.fetchSchedule(id)])
    }

    @Test
    func observeChanges_같은여행일정변경_다시조회() async {
        let trips = StubTripRepository()
        let schedules = StubScheduleRepository()
        let viewModel = makeViewModel(trips, schedules)
        await viewModel.load()
        let observing = Task { await viewModel.observeChanges() }
        await trips.waitForSubscribers(count: 1)

        await trips.send(.scheduleChanged(id))
        await schedules.waitForCalls(count: 2)

        #expect(await schedules.calls == [.fetchSchedule(id), .fetchSchedule(id)])
        observing.cancel()
    }

    @Test
    func observeChanges_다른여행일정변경_무시() async {
        let trips = StubTripRepository()
        let viewModel = makeViewModel(trips, StubScheduleRepository())
        await viewModel.load()
        let observing = Task { await viewModel.observeChanges() }
        await trips.waitForSubscribers(count: 1)

        await trips.send(.scheduleChanged(TripID(TripFixtureValue.confirmedTrip)))
        // 뒤따르는 같은 여행 변경으로, 두 번째 조회가 이 변경 때문인지로 무시를 확인한다.
        await trips.send(.updated(id))
        await trips.waitForCalls(count: 2)

        #expect(await trips.calls.count == 2)
        observing.cancel()
    }

    private func loadedState(_ viewModel: TripDetailViewModel) -> TripDetailViewState? {
        guard case let .loaded(state, _) = viewModel.state else { return nil }
        return state
    }

    private func makeViewModel(_ trips: StubTripRepository, _ schedules: StubScheduleRepository) -> TripDetailViewModel {
        TripDetailViewModel(
            id: id,
            tripRepository: trips,
            candidateRepository: StubCandidateRepository(),
            scheduleRepository: schedules,
            calendar: TripCalendar.seoul,
            today: { .fixture(2026, 12, 9) },
            onClosed: {}
        )
    }
}
