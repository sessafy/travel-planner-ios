//
//  TripEditViewModelShrinkTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

/// 기간을 바꿀 때 지워질 일정 경고(결정 S7).
@MainActor
@Suite("TripEditViewModel 기간 축소 경고")
struct TripEditViewModelShrinkTests {
    private let id = TripID(TripFixtureValue.trip)

    private static var failingSchedules: StubScheduleRepository {
        StubScheduleRepository(fetchScheduleResult: .failure(.unavailable))
    }

    /// 강릉 3일 중 1·3일차에 장소가 있다.
    private static var thirdDayFilled: StubScheduleRepository {
        StubScheduleRepository(fetchScheduleResult: .success(TripSchedule(days: [
            ScheduleDay(day: 1, date: TripFixtureValue.gangneungStart, items: [.fixture()]),
            ScheduleDay(day: 2, date: TripFixtureValue.gangneungSecondDay, items: []),
            ScheduleDay(day: 3, date: TripFixtureValue.gangneungEnd, items: [.fixture()]),
        ])))
    }

    // MARK: 기간 축소 경고 — 일정을 못 읽음(기간만으로 판단)

    @Test
    func requiresShrinkWarning_일정못읽음_종료일앞당김_true() async {
        let viewModel = await loadedViewModel(schedules: Self.failingSchedules)

        viewModel.setEndDate(.fixture(2026, 12, 28))

        #expect(viewModel.requiresShrinkWarning)
    }

    @Test
    func requiresShrinkWarning_일정못읽음_기간늘림_false() async {
        let viewModel = await loadedViewModel(schedules: Self.failingSchedules)

        viewModel.setEndDate(.fixture(2026, 12, 31))

        #expect(!viewModel.requiresShrinkWarning)
    }

    @Test
    func requiresShrinkWarning_일정못읽음_뒤로옮김_true() async {
        let viewModel = await loadedViewModel(schedules: Self.failingSchedules)

        viewModel.setStartDate(.fixture(2026, 12, 28))
        viewModel.setEndDate(.fixture(2026, 12, 30))

        #expect(viewModel.requiresShrinkWarning)
    }

    @Test
    func requiresShrinkWarning_일정못읽음_removedDays비어있음() async {
        let viewModel = await loadedViewModel(schedules: Self.failingSchedules)

        viewModel.setEndDate(.fixture(2026, 12, 27))

        #expect(viewModel.removedDays.isEmpty)
    }

    @Test
    func requiresShrinkWarning_그대로_false() async {
        #expect(await !loadedViewModel().requiresShrinkWarning)
    }

    @Test
    func load_일정읽기실패_화면은그린다() async {
        let viewModel = await loadedViewModel(schedules: Self.failingSchedules)

        #expect(viewModel.original != nil)
        #expect(viewModel.loadFailure == nil)
    }

    // MARK: 기간 축소 경고 — 일정을 읽음(결정 S7)

    @Test
    func requiresShrinkWarning_범위밖DAY에장소_true() async {
        let viewModel = await loadedViewModel(schedules: Self.thirdDayFilled)

        viewModel.setEndDate(.fixture(2026, 12, 28))

        #expect(viewModel.requiresShrinkWarning)
        #expect(viewModel.removedDays == [3])
    }

    @Test
    func requiresShrinkWarning_범위밖DAY가비었음_false() async {
        // 기본 일정은 1일차에만 장소가 있다.
        let viewModel = await loadedViewModel()

        viewModel.setEndDate(.fixture(2026, 12, 28))

        #expect(!viewModel.requiresShrinkWarning)
    }

    @Test
    func requiresShrinkWarning_시작일만늦추고길이같음_false() async {
        let viewModel = await loadedViewModel(schedules: Self.thirdDayFilled)

        viewModel.setStartDate(.fixture(2026, 12, 28))
        viewModel.setEndDate(.fixture(2026, 12, 30))

        #expect(!viewModel.requiresShrinkWarning)
    }

    @Test
    func removedDays_여러날지워짐_장소있는날만오름차순() async {
        let viewModel = await loadedViewModel(schedules: Self.thirdDayFilled)

        viewModel.setEndDate(.fixture(2026, 12, 27))

        // 2일차는 비어 있어 빠진다.
        #expect(viewModel.removedDays == [3])
    }

    private func loadedViewModel(
        schedules: StubScheduleRepository = StubScheduleRepository()
    ) async -> TripEditViewModel {
        let viewModel = TripEditViewModel(
            id: id,
            tripRepository: StubTripRepository(),
            scheduleRepository: schedules,
            calendar: TripCalendar.seoul,
            today: { .fixture(2026, 12, 9) },
            onSaved: {}
        )
        await viewModel.load()
        return viewModel
    }
}
