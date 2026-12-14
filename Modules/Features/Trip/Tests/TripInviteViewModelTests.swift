//
//  TripInviteViewModelTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

@MainActor
@Suite("TripInviteViewModel")
struct TripInviteViewModelTests {
    private let id = TripID(TripFixtureValue.trip)
    private let scheme = "travelplanner"

    @Test
    func load_성공_서버값으로초대화면() async {
        let viewModel = makeViewModel(StubTripRepository())

        await viewModel.load()

        #expect(viewModel.state == .loaded(TripInviteViewState(detail: .fixture(), scheme: scheme)))
    }

    @Test
    func load_요청한여행을읽는다() async {
        let repository = StubTripRepository()
        let viewModel = makeViewModel(repository)

        await viewModel.load()

        #expect(await repository.calls == [.fetchTrip(id)])
    }

    @Test
    func load_실패_failed() async {
        let viewModel = makeViewModel(StubTripRepository(fetchTripResult: .failure(.unavailable)))

        await viewModel.load()

        #expect(viewModel.state == .failed(.unavailable))
    }

    @Test
    func load_실패뒤다시시도_성공() async {
        let repository = StubTripRepository(fetchTripResult: .failure(.unavailable))
        let viewModel = makeViewModel(repository)
        await viewModel.load()
        await repository.setFetchTripResult(.success(.fixture()))

        await viewModel.load()

        #expect(viewModel.state == .loaded(TripInviteViewState(detail: .fixture(), scheme: scheme)))
    }

    @Test
    func load_취소됨_상태를바꾸지않음() async {
        let viewModel = makeViewModel(StubTripRepository(fetchTripResult: .failure(.unavailable)))

        let task = Task { await viewModel.load() }
        task.cancel()
        await task.value

        #expect(viewModel.state == .loading)
    }

    private func makeViewModel(_ repository: StubTripRepository) -> TripInviteViewModel {
        TripInviteViewModel(id: id, tripRepository: repository, inviteLinkScheme: scheme)
    }
}
