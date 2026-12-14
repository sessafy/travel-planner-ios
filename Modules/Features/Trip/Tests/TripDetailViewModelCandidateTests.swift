//
//  TripDetailViewModelCandidateTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

/// 상세의 후보·반응 현황 읽기와 칩 반응 저장(결정 C6·C7).
@MainActor
@Suite("TripDetailViewModel 후보·반응")
struct TripDetailViewModelCandidateTests {
    private let id = TripID(TripFixtureValue.trip)
    private let candidateID = PlaceCandidateID(TripFixtureValue.candidate)

    @Test
    func load_세읽기성공_후보와묶음을그린다() async throws {
        let viewModel = makeViewModel(StubTripRepository(), StubCandidateRepository())

        await viewModel.load()

        let state = try #require(loadedState(viewModel))
        #expect(state.candidates.map(\.reactionGroup) == [.allLike, nil])
    }

    @Test
    func load_세읽기성공_멤버응답여부를채운다() async throws {
        let viewModel = makeViewModel(StubTripRepository(), StubCandidateRepository())

        await viewModel.load()

        #expect(try #require(loadedState(viewModel)).members.map(\.hasResponded) == [true, false])
    }

    @Test
    func load_후보읽기실패_failed() async {
        let candidates = StubCandidateRepository(fetchCandidatesResult: .failure(.unavailable))
        let viewModel = makeViewModel(StubTripRepository(), candidates)

        await viewModel.load()

        #expect(viewModel.state == .failed(.unavailable))
    }

    @Test
    func load_현황읽기실패_failed() async {
        let candidates = StubCandidateRepository(fetchReactionStatusResult: .failure(.notFound))
        let viewModel = makeViewModel(StubTripRepository(), candidates)

        await viewModel.load()

        #expect(viewModel.state == .failed(.notFound))
    }

    @Test
    func load_후보는추가한순으로읽는다() async {
        let candidates = StubCandidateRepository()
        let viewModel = makeViewModel(StubTripRepository(), candidates)

        await viewModel.load()

        #expect(await candidates.calls.contains(.fetchCandidates(id, .added)))
    }

    @Test
    func observeChanges_같은여행후보변경_다시조회() async {
        let trips = StubTripRepository()
        let viewModel = makeViewModel(trips, StubCandidateRepository())
        await viewModel.load()
        let observing = Task { await viewModel.observeChanges() }
        await trips.waitForSubscribers(count: 1)

        await trips.send(.candidatesChanged(id))
        await trips.waitForCalls(count: 2)

        #expect(await trips.calls == [.fetchTrip(id), .fetchTrip(id)])
        observing.cancel()
    }

    @Test
    func observeChanges_다른여행후보변경_무시() async {
        let trips = StubTripRepository()
        let viewModel = makeViewModel(trips, StubCandidateRepository())
        await viewModel.load()
        let observing = Task { await viewModel.observeChanges() }
        await trips.waitForSubscribers(count: 1)

        await trips.send(.candidatesChanged(TripID(TripFixtureValue.confirmedTrip)))
        // 뒤따르는 같은 여행 변경으로, 두 번째 조회가 이 변경 때문인지로 무시를 확인한다.
        await trips.send(.updated(id))
        await trips.waitForCalls(count: 2)

        #expect(await trips.calls.count == 2)
        observing.cancel()
    }

    @Test
    func react_좋아요_저장소에저장() async {
        let candidates = StubCandidateRepository()
        let viewModel = makeViewModel(StubTripRepository(), candidates)

        await viewModel.react(candidateID: candidateID, reaction: .like)

        #expect(await candidates.calls == [.setReaction(id, candidateID, .like)])
    }

    @Test
    func react_nil_반응을지운다() async {
        let candidates = StubCandidateRepository()
        let viewModel = makeViewModel(StubTripRepository(), candidates)

        await viewModel.react(candidateID: candidateID, reaction: nil)

        #expect(await candidates.calls == [.setReaction(id, candidateID, nil)])
    }

    @Test
    func react_실패_알림과되돌림() async {
        let candidates = StubCandidateRepository(setReactionResult: .failure(.alreadyConfirmed))
        let viewModel = makeViewModel(StubTripRepository(), candidates)
        await viewModel.load()

        await viewModel.react(candidateID: candidateID, reaction: .like)

        #expect(viewModel.failure == .alreadyConfirmed)
        #expect(viewModel.reactionRollbackCount == 1)
    }

    @Test
    func react_실패_다시읽는다() async {
        let trips = StubTripRepository()
        let candidates = StubCandidateRepository(setReactionResult: .failure(.unavailable))
        let viewModel = makeViewModel(trips, candidates)
        await viewModel.load()

        await viewModel.react(candidateID: candidateID, reaction: .like)

        #expect(await trips.calls == [.fetchTrip(id), .fetchTrip(id)])
    }

    @Test
    func react_같은후보진행중_두번째탭무시() async {
        let candidates = StubCandidateRepository()
        await candidates.holdNextReaction()
        let viewModel = makeViewModel(StubTripRepository(), candidates)
        let first = Task { await viewModel.react(candidateID: candidateID, reaction: .like) }
        await candidates.waitForCalls(count: 1)

        await viewModel.react(candidateID: candidateID, reaction: .dislike)
        await candidates.releaseHeldReactions()
        await first.value

        #expect(await candidates.calls == [.setReaction(id, candidateID, .like)])
    }

    @Test
    func react_진행중_후보를표시하고끝나면지운다() async {
        let candidates = StubCandidateRepository()
        await candidates.holdNextReaction()
        let viewModel = makeViewModel(StubTripRepository(), candidates)
        let first = Task { await viewModel.react(candidateID: candidateID, reaction: .like) }
        await candidates.waitForCalls(count: 1)

        #expect(viewModel.reactingCandidateIDs == [candidateID])
        await candidates.releaseHeldReactions()
        await first.value
        #expect(viewModel.reactingCandidateIDs.isEmpty)
    }

    @Test
    func startReaction_부르자마자_저장중으로표시() async {
        let candidates = StubCandidateRepository()
        await candidates.holdNextReaction()
        let viewModel = makeViewModel(StubTripRepository(), candidates)

        let task = viewModel.startReaction(candidateID: candidateID, reaction: .like)

        #expect(viewModel.reactingCandidateIDs == [candidateID])
        await candidates.waitForCalls(count: 1)
        await candidates.releaseHeldReactions()
        await task?.value
    }

    @Test
    func startReaction_같은후보진행중_두번째탭무시() async {
        let candidates = StubCandidateRepository()
        await candidates.holdNextReaction()
        let viewModel = makeViewModel(StubTripRepository(), candidates)

        let first = viewModel.startReaction(candidateID: candidateID, reaction: .like)
        let second = viewModel.startReaction(candidateID: candidateID, reaction: .dislike)
        await candidates.waitForCalls(count: 1)
        await candidates.releaseHeldReactions()
        await first?.value

        #expect(second == nil)
        #expect(await candidates.calls == [.setReaction(id, candidateID, .like)])
    }

    private func loadedState(_ viewModel: TripDetailViewModel) -> TripDetailViewState? {
        guard case let .loaded(state, _) = viewModel.state else {
            return nil
        }
        return state
    }

    private func makeViewModel(
        _ trips: StubTripRepository,
        _ candidates: StubCandidateRepository,
        schedules: StubScheduleRepository = StubScheduleRepository()
    ) -> TripDetailViewModel {
        TripDetailViewModel(
            id: id,
            tripRepository: trips,
            candidateRepository: candidates,
            scheduleRepository: schedules,
            calendar: TripCalendar.seoul,
            today: { .fixture(2026, 12, 9) },
            onClosed: {}
        )
    }
}
