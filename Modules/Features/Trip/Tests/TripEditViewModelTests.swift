//
//  TripEditViewModelTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

/// 픽스처 여행 기간은 2026.12.27 ~ 12.29 다.
@MainActor
@Suite("TripEditViewModel")
struct TripEditViewModelTests {
    private static let today = LocalDate.fixture(2026, 12, 9)
    private let id = TripID(TripFixtureValue.trip)

    @Test
    func load_지금값으로채운다() async {
        let viewModel = makeViewModel()

        await viewModel.load()

        #expect(viewModel.name == "강릉 바다 보러 가자")
        #expect(viewModel.startDate == TripFixtureValue.gangneungStart)
        #expect(viewModel.endDate == TripFixtureValue.gangneungEnd)
    }

    @Test
    func requiresShrinkWarning_종료일앞당김_true() async {
        let viewModel = await loadedViewModel()

        viewModel.setEndDate(.fixture(2026, 12, 28))

        #expect(viewModel.requiresShrinkWarning)
    }

    @Test
    func requiresShrinkWarning_기간늘림_false() async {
        let viewModel = await loadedViewModel()

        viewModel.setEndDate(.fixture(2026, 12, 31))

        #expect(!viewModel.requiresShrinkWarning)
    }

    @Test
    func requiresShrinkWarning_뒤로옮김_true() async {
        let viewModel = await loadedViewModel()

        viewModel.setStartDate(.fixture(2026, 12, 28))
        viewModel.setEndDate(.fixture(2026, 12, 30))

        #expect(viewModel.requiresShrinkWarning)
    }

    @Test
    func requiresShrinkWarning_그대로_false() async {
        #expect(await !loadedViewModel().requiresShrinkWarning)
    }

    @Test
    func save_성공_onSaved호출() async {
        var savedCount = 0
        let viewModel = makeViewModel { savedCount += 1 }
        await viewModel.load()

        await viewModel.save()

        #expect(savedCount == 1)
    }

    @Test
    func save_alreadyConfirmed_알림() async {
        var savedCount = 0
        let viewModel = makeViewModel(StubTripRepository(updateTripResult: .failure(.alreadyConfirmed))) {
            savedCount += 1
        }
        await viewModel.load()

        await viewModel.save()

        #expect(viewModel.failure == .request(.alreadyConfirmed))
        #expect(savedCount == 0)
    }

    @Test
    func canSave_확정된여행_false() async {
        let viewModel = makeViewModel(StubTripRepository(fetchTripResult: .success(.fixture(phase: .confirmed))))

        await viewModel.load()

        #expect(viewModel.isConfirmed)
        #expect(!viewModel.canSave)
    }

    @Test
    func save_빈이름_nil로보낸다() async {
        let trips = StubTripRepository()
        let viewModel = makeViewModel(trips)
        await viewModel.load()
        viewModel.name = " "

        await viewModel.save()

        let revision = TripRevision(
            title: nil,
            startDate: TripFixtureValue.gangneungStart,
            endDate: TripFixtureValue.gangneungEnd
        )
        #expect(await trips.calls.last == .updateTrip(id, revision))
    }

    @Test
    func load_실패_loadFailure설정() async {
        let viewModel = makeViewModel(StubTripRepository(fetchTripResult: .failure(.unavailable)))

        await viewModel.load()

        #expect(viewModel.loadFailure == .unavailable)
        #expect(viewModel.original == nil)
    }

    @Test
    func load_실패후재시도성공_loadFailure해제() async {
        let trips = StubTripRepository(fetchTripResult: .failure(.unavailable))
        let viewModel = makeViewModel(trips)
        await viewModel.load()
        await trips.setFetchTripResult(.success(.fixture()))

        await viewModel.load()

        #expect(viewModel.loadFailure == nil)
        #expect(viewModel.original != nil)
    }

    @Test
    func load_이미읽음_다시읽지않는다() async {
        let trips = StubTripRepository()
        let viewModel = makeViewModel(trips)
        await viewModel.load()

        await viewModel.load()

        #expect(await trips.calls == [.fetchTrip(id)])
    }

    @Test
    func setStartDate_오늘이전_오늘로() async {
        let viewModel = await loadedViewModel()

        viewModel.setStartDate(.fixture(2026, 12, 1))

        #expect(viewModel.startDate == Self.today)
    }

    @Test
    func canSave_이미시작한여행_false() async {
        let viewModel = makeViewModel(today: .fixture(2026, 12, 28))

        await viewModel.load()

        #expect(viewModel.hasStarted)
        #expect(!viewModel.canSave)
    }

    @Test
    func canSave_이름15자초과_false() async {
        let viewModel = await loadedViewModel()

        viewModel.name = String(repeating: "가", count: TripNameRule.maximumLength + 1)

        #expect(viewModel.isNameTooLong)
        #expect(!viewModel.canSave)
    }

    @Test
    func save_화면을연채자정을넘김_보내지않고오늘로당긴다() async {
        let trips = StubTripRepository()
        var currentDay = Self.today
        let viewModel = TripEditViewModel(
            id: id,
            tripRepository: trips,
            calendar: TripCalendar.seoul,
            today: { currentDay },
            onSaved: {}
        )
        await viewModel.load()
        viewModel.setStartDate(Self.today)
        currentDay = .fixture(2026, 12, 10)

        await viewModel.save()

        #expect(await !trips.calls.contains {
            if case .updateTrip = $0 {
                true
            } else {
                false
            }
        })
        #expect(viewModel.startDate == currentDay)
        #expect(viewModel.failure == .request(.invalidPeriod))
    }

    @Test
    func save_자정을넘겨이미시작한여행_보내지않고알림() async {
        let trips = StubTripRepository(fetchTripResult: .success(.fixture(startDate: Self.today)))
        var currentDay = Self.today
        let viewModel = TripEditViewModel(
            id: id,
            tripRepository: trips,
            calendar: TripCalendar.seoul,
            today: { currentDay },
            onSaved: {}
        )
        await viewModel.load()
        currentDay = .fixture(2026, 12, 10)

        await viewModel.save()

        #expect(await trips.calls == [.fetchTrip(id)])
        #expect(viewModel.failure == .started)
    }

    @Test
    func canSave_시작일이오늘_true() async {
        let viewModel = makeViewModel(
            StubTripRepository(fetchTripResult: .success(.fixture(startDate: Self.today))),
            today: Self.today
        )

        await viewModel.load()

        #expect(viewModel.canSave)
    }

    @Test
    func save_확정된여행_보내지않고alreadyConfirmed() async {
        let trips = StubTripRepository(fetchTripResult: .success(.fixture(phase: .confirmed)))
        let viewModel = makeViewModel(trips)
        await viewModel.load()

        await viewModel.save()

        #expect(await trips.calls == [.fetchTrip(id)])
        #expect(viewModel.failure == .request(.alreadyConfirmed))
    }

    private func loadedViewModel() async -> TripEditViewModel {
        let viewModel = makeViewModel()
        await viewModel.load()
        return viewModel
    }

    private func makeViewModel(
        _ trips: StubTripRepository = StubTripRepository(),
        today: LocalDate = Self.today,
        onSaved: @escaping () -> Void = {}
    ) -> TripEditViewModel {
        TripEditViewModel(
            id: id,
            tripRepository: trips,
            calendar: TripCalendar.seoul,
            today: { today },
            onSaved: onSaved
        )
    }
}
