//
//  TripDetailViewModelTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

@MainActor
@Suite("TripDetailViewModel")
struct TripDetailViewModelTests {
    private let id = TripID(TripFixtureValue.trip)

    @Test("계획자·의견 받는 중이면 수정·삭제")
    func menuItems_plannerCollecting_editAndDelete() async {
        let viewModel = makeViewModel(StubTripRepository(fetchTripResult: .success(.fixture(myRole: .planner))))

        await viewModel.load()

        #expect(viewModel.menuItems == [.edit, .delete])
    }

    @Test("계획자·확정이면 삭제만")
    func menuItems_plannerConfirmed_deleteOnly() async {
        let detail = TripDetail.fixture(phase: .confirmed, myRole: .planner)
        let viewModel = makeViewModel(StubTripRepository(fetchTripResult: .success(detail)))

        await viewModel.load()

        #expect(viewModel.menuItems == [.delete])
    }

    @Test("동행자면 나가기")
    func menuItems_companion_leave() async {
        let viewModel = makeViewModel(StubTripRepository(fetchTripResult: .success(.fixture(myRole: .companion))))

        await viewModel.load()

        #expect(viewModel.menuItems == [.leave])
    }

    @Test
    func load_실패_failed이고메뉴없음() async {
        let viewModel = makeViewModel(StubTripRepository(fetchTripResult: .failure(.notFound)))

        await viewModel.load()

        #expect(viewModel.state == .failed(.notFound))
        #expect(viewModel.menuItems.isEmpty)
    }

    @Test
    func delete_성공_onClosed호출() async {
        var closedCount = 0
        let viewModel = makeViewModel(StubTripRepository()) { closedCount += 1 }

        await viewModel.delete()

        #expect(closedCount == 1)
        #expect(viewModel.failure == nil)
    }

    @Test
    func delete_실패_failure설정하고onClosed안부름() async {
        var closedCount = 0
        let viewModel = makeViewModel(StubTripRepository(deleteTripResult: .failure(.notPlanner))) { closedCount += 1 }

        await viewModel.delete()

        #expect(closedCount == 0)
        #expect(viewModel.failure == .notPlanner)
    }

    @Test
    func delete_진행중중복호출_한번만요청() async {
        let trips = StubTripRepository()
        let viewModel = makeViewModel(trips)

        async let first: Void = viewModel.delete()
        async let second: Void = viewModel.delete()
        _ = await (first, second)

        #expect(await trips.calls == [.deleteTrip(id)])
    }

    @Test
    func leave_plannerCannotLeave_알림() async {
        var closedCount = 0
        let trips = StubTripRepository(leaveTripResult: .failure(.plannerCannotLeave))
        let viewModel = makeViewModel(trips) { closedCount += 1 }

        await viewModel.leave()

        #expect(viewModel.failure == .plannerCannotLeave)
        #expect(closedCount == 0)
    }

    @Test
    func observeChanges_같은여행updated_다시조회() async {
        let trips = StubTripRepository()
        let viewModel = makeViewModel(trips)
        await viewModel.load()
        let observing = Task { await viewModel.observeChanges() }
        await trips.waitForSubscribers(count: 1)

        await trips.send(.updated(id))
        await trips.waitForCalls(count: 2)

        #expect(await trips.calls == [.fetchTrip(id), .fetchTrip(id)])
        observing.cancel()
    }

    @Test
    func observeChanges_다른여행updated_무시() async {
        let trips = StubTripRepository()
        let viewModel = makeViewModel(trips)
        await viewModel.load()
        let observing = Task { await viewModel.observeChanges() }
        await trips.waitForSubscribers(count: 1)

        await trips.send(.updated(TripID(TripFixtureValue.confirmedTrip)))
        // 다른 여행 변경 뒤 같은 여행 변경을 보내, 두 번째 조회가 같은 여행 변경 때문인지로 무시를 확인한다.
        await trips.send(.updated(id))
        await trips.waitForCalls(count: 2)

        #expect(await trips.calls.count == 2)
        observing.cancel()
    }

    @Test("계획자라도 이미 시작한 여행이면 삭제만")
    func menuItems_plannerStarted_deleteOnly() async {
        let viewModel = makeViewModel(
            StubTripRepository(fetchTripResult: .success(.fixture(myRole: .planner))),
            today: .fixture(2026, 12, 28)
        )

        await viewModel.load()

        #expect(viewModel.menuItems == [.delete])
    }

    @Test("계획자·시작일이 오늘이면 수정·삭제")
    func menuItems_plannerStartsToday_editAndDelete() async {
        let today = LocalDate.fixture(2026, 12, 27)
        let viewModel = makeViewModel(
            StubTripRepository(fetchTripResult: .success(.fixture(startDate: today, myRole: .planner))),
            today: today
        )

        await viewModel.load()

        #expect(viewModel.menuItems == [.edit, .delete])
    }

    @Test
    func refresh_변경알림읽기에밀림_최신읽기실패를알린다() async {
        let trips = StubTripRepository()
        let viewModel = makeViewModel(trips)
        await viewModel.load()
        await trips.holdNextRead()
        let pulled = Task { await viewModel.refresh() }
        await trips.waitForCalls(count: 2)
        await trips.setFetchTripResult(.failure(.unavailable))
        // 화면 재진입처럼 알림을 띄우지 않는 다시 읽기가 뒤에 시작해 먼저 끝난다.
        await viewModel.load()

        await trips.releaseHeldReads()
        await pulled.value

        #expect(viewModel.failure == .unavailable)
    }

    @Test
    func refresh_실패_기존화면유지하고failure설정() async throws {
        let trips = StubTripRepository()
        let viewModel = makeViewModel(trips)
        await viewModel.load()
        let before = try #require(loadedState(viewModel))
        await trips.setFetchTripResult(.failure(.unavailable))

        await viewModel.refresh()

        #expect(viewModel.state == .loaded(before, isRefreshing: false))
        #expect(viewModel.failure == .unavailable)
    }

    @Test
    func load_이미loaded_화면을두고다시읽는다() async {
        let trips = StubTripRepository()
        let viewModel = makeViewModel(trips)
        await viewModel.load()
        await trips.setFetchTripResult(.failure(.unavailable))

        await viewModel.load()

        #expect(loadedState(viewModel) != nil)
        #expect(viewModel.failure == nil)
    }

    @Test
    func reload_겹쳐서먼저시작한쪽이늦게실패_새결과를유지() async throws {
        let trips = StubTripRepository()
        let viewModel = makeViewModel(trips)
        await viewModel.load()
        await trips.holdNextRead()
        let first = Task { await viewModel.refresh() }
        await trips.waitForCalls(count: 2)
        await trips.setFetchTripResult(.success(.fixture(title: "새 이름")))
        await viewModel.refresh()
        await trips.setFetchTripResult(.failure(.unavailable))

        await trips.releaseHeldReads()
        await first.value

        #expect(try #require(loadedState(viewModel)).title == "새 이름")
    }

    private func loadedState(_ viewModel: TripDetailViewModel) -> TripDetailViewState? {
        guard case let .loaded(state, _) = viewModel.state else {
            return nil
        }
        return state
    }

    private func makeViewModel(
        _ trips: StubTripRepository,
        candidates: StubCandidateRepository = StubCandidateRepository(),
        schedules: StubScheduleRepository = StubScheduleRepository(),
        today: LocalDate = .fixture(2026, 12, 9),
        onClosed: @escaping () -> Void = {}
    ) -> TripDetailViewModel {
        TripDetailViewModel(
            id: id,
            tripRepository: trips,
            candidateRepository: candidates,
            scheduleRepository: schedules,
            calendar: TripCalendar.seoul,
            today: { today },
            onClosed: onClosed
        )
    }
}
