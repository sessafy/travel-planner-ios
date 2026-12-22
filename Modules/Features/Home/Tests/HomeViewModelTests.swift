//
//  HomeViewModelTests.swift
//  HomeTests
//

import Domain
import DomainTesting
@testable import Home
import Testing

@MainActor
@Suite("HomeViewModel")
struct HomeViewModelTests {
    @Test
    func load_성공_loaded이고한목록에담긴다() async throws {
        let viewModel = makeViewModel()

        await viewModel.load()

        let state = try #require(loadedState(viewModel))
        #expect(state.trips.map(\.id) == [TripID(TripFixtureValue.trip), TripID(TripFixtureValue.confirmedTrip)])
        #expect(state.trips.map(\.status) == [.collecting, .confirmed])
    }

    @Test
    func load_빈목록_isEmpty() async throws {
        let viewModel = makeViewModel(trips: StubTripRepository(fetchMyTripsResult: .success([])))

        await viewModel.load()

        #expect(try #require(loadedState(viewModel)).isEmpty)
    }

    @Test
    func load_목록실패_failed() async {
        let viewModel = makeViewModel(trips: StubTripRepository(fetchMyTripsResult: .failure(.unavailable)))

        await viewModel.load()

        #expect(viewModel.state == .failed(.unavailable))
    }

    @Test
    func load_닉네임만실패_loaded이고nickname은nil() async throws {
        let viewModel = makeViewModel(members: StubMemberRepository(fetchMeResult: .failure(.unavailable)))

        await viewModel.load()

        #expect(try #require(loadedState(viewModel)).nickname == nil)
    }

    @Test
    func load_성공_닉네임을채운다() async throws {
        let viewModel = makeViewModel()

        await viewModel.load()

        #expect(try #require(loadedState(viewModel)).nickname == Member.sample.nickname)
    }

    @Test
    func refresh_실패_기존데이터유지하고failure설정() async throws {
        let trips = StubTripRepository()
        let viewModel = makeViewModel(trips: trips)
        await viewModel.load()
        let before = try #require(loadedState(viewModel))
        await trips.setFetchMyTripsResult(.failure(.unavailable))

        await viewModel.refresh()

        #expect(viewModel.state == .loaded(before, isRefreshing: false))
        #expect(viewModel.failure == .unavailable)
    }

    @Test
    func refresh_성공_새목록() async throws {
        let trips = StubTripRepository()
        let viewModel = makeViewModel(trips: trips)
        await viewModel.load()
        await trips.setFetchMyTripsResult(.success([]))

        await viewModel.refresh()

        #expect(try #require(loadedState(viewModel)).isEmpty)
    }

    @Test
    func load_이미loaded_목록을두고다시읽는다() async {
        let trips = StubTripRepository()
        let viewModel = makeViewModel(trips: trips)
        await viewModel.load()
        await trips.setFetchMyTripsResult(.failure(.unavailable))

        await viewModel.load()

        #expect(loadedState(viewModel) != nil)
        #expect(viewModel.failure == nil)
    }

    @Test
    func observeChanges_변경신호_다시조회한다() async {
        let trips = StubTripRepository()
        let viewModel = makeViewModel(trips: trips)
        await viewModel.load()
        let observing = Task { await viewModel.observeChanges() }
        await trips.waitForSubscribers(count: 1)

        await trips.send(.created(TripID(TripFixtureValue.trip)))
        await trips.waitForCalls(count: 2)

        #expect(await trips.calls == [.fetchMyTrips, .fetchMyTrips])
        observing.cancel()
    }

    @Test
    func observeChanges_후보변경_다시조회하지않는다() async {
        let trips = StubTripRepository()
        let viewModel = makeViewModel(trips: trips)
        await viewModel.load()
        let observing = Task { await viewModel.observeChanges() }
        await trips.waitForSubscribers(count: 1)

        await trips.send(.candidatesChanged(TripID(TripFixtureValue.trip)))
        await trips.send(.reactionChanged(TripID(TripFixtureValue.trip)))
        // 뒤따르는 변경 하나로, 두 번째 조회가 이 변경 때문인지로 무시를 확인한다.
        await trips.send(.updated(TripID(TripFixtureValue.trip)))
        await trips.waitForCalls(count: 2)

        #expect(await trips.calls.count == 2)
        observing.cancel()
    }

    @Test
    func observeChanges_일정변경_다시조회하지않는다() async {
        let trips = StubTripRepository()
        let viewModel = makeViewModel(trips: trips)
        await viewModel.load()
        let observing = Task { await viewModel.observeChanges() }
        await trips.waitForSubscribers(count: 1)

        await trips.send(.scheduleChanged(TripID(TripFixtureValue.trip)))
        // 뒤따르는 변경 하나로, 두 번째 조회가 이 변경 때문인지로 무시를 확인한다.
        await trips.send(.updated(TripID(TripFixtureValue.trip)))
        await trips.waitForCalls(count: 2)

        #expect(await trips.calls.count == 2)
        observing.cancel()
    }

    @Test
    func reload_겹쳐서먼저시작한쪽이늦게실패_새목록을유지() async throws {
        let trips = StubTripRepository()
        let viewModel = makeViewModel(trips: trips)
        await viewModel.load()
        await trips.holdNextRead()
        let first = Task { await viewModel.refresh() }
        await trips.waitForCalls(count: 2)
        await trips.setFetchMyTripsResult(.success([]))
        await viewModel.refresh()
        await trips.setFetchMyTripsResult(.failure(.unavailable))

        await trips.releaseHeldReads()
        await first.value

        #expect(try #require(loadedState(viewModel)).isEmpty)
    }

    @Test
    func refresh_변경알림읽기에밀림_최신읽기실패를알린다() async {
        let trips = StubTripRepository()
        let viewModel = makeViewModel(trips: trips)
        await viewModel.load()
        await trips.holdNextRead()
        let pulled = Task { await viewModel.refresh() }
        await trips.waitForCalls(count: 2)
        await trips.setFetchMyTripsResult(.failure(.unavailable))
        // 화면 재진입처럼 알림을 띄우지 않는 다시 읽기가 뒤에 시작해 먼저 끝난다.
        await viewModel.load()

        await trips.releaseHeldReads()
        await pulled.value

        #expect(viewModel.failure == .unavailable)
    }

    private func makeViewModel(
        trips: StubTripRepository = StubTripRepository(),
        members: StubMemberRepository = StubMemberRepository()
    ) -> HomeViewModel {
        HomeViewModel(tripRepository: trips, memberRepository: members)
    }

    private func loadedState(_ viewModel: HomeViewModel) -> HomeViewState? {
        guard case let .loaded(state, _) = viewModel.state else {
            return nil
        }
        return state
    }
}
