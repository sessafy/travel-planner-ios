//
//  TripDetailViewModelPendingReactionTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

/// 여행을 열 때 후보 반응을 먼저 보일지 정한다.
@MainActor
@Suite("TripDetailViewModel 먼저 보일 후보 반응")
struct TripDetailViewModelPendingReactionTests {
    private static let reactedList = PlaceCandidateList.fixture(candidates: [
        .fixture(myReaction: .like),
        .fixture(id: PlaceCandidateID(TripFixtureValue.secondCandidate), myReaction: .dislike),
    ])
    private static let partlyReactedList = PlaceCandidateList.fixture(candidates: [
        .fixture(myReaction: .like),
        .fixture(id: PlaceCandidateID(TripFixtureValue.secondCandidate)),
    ])

    @Test
    func load_동행자가일부만반응_반응안한후보부터() async throws {
        let viewModel = makeViewModel(candidates: stub(Self.partlyReactedList))

        await viewModel.load()

        let pending = try #require(viewModel.pendingReaction)
        #expect(pending.state == .loaded)
        #expect(pending.session.current?.id == PlaceCandidateID(TripFixtureValue.secondCandidate))
        #expect(pending.session.total == 1)
    }

    @Test
    func load_동행자가모두반응_바로상세() async {
        let viewModel = makeViewModel(candidates: stub(Self.reactedList))

        await viewModel.load()

        #expect(viewModel.pendingReaction == nil)
    }

    @Test
    func load_후보없음_바로상세() async {
        let viewModel = makeViewModel(candidates: stub(.fixture(candidates: [])))

        await viewModel.load()

        #expect(viewModel.pendingReaction == nil)
    }

    @Test(arguments: [
        TripDetail.fixture(myRole: .planner),
        .fixture(phase: .confirmed, myRole: .companion),
    ])
    func load_계획자나확정된여행_반응안했어도바로상세(detail: TripDetail) async {
        let viewModel = makeViewModel(detail: detail, candidates: stub(Self.partlyReactedList))

        await viewModel.load()

        #expect(viewModel.pendingReaction == nil)
    }

    @Test
    func refresh_상세를보는중후보가늘어도_상세유지() async {
        let candidates = stub(Self.reactedList)
        let viewModel = makeViewModel(candidates: candidates)
        await viewModel.load()
        await candidates.setFetchCandidatesResult(.success(Self.partlyReactedList))

        await viewModel.refresh()

        #expect(viewModel.pendingReaction == nil)
    }

    @Test
    func finishReactions_남긴반응이바로상세에보인다() async throws {
        let candidates = stub(Self.partlyReactedList)
        let viewModel = makeViewModel(candidates: candidates)
        await viewModel.load()
        let pending = try #require(viewModel.pendingReaction)
        await pending.react(.dislike)?.value

        let reloading = viewModel.finishReactions()

        #expect(viewModel.pendingReaction == nil)
        guard case let .loaded(state, _) = viewModel.state else {
            Issue.record("상세가 loaded 가 아니다")
            return
        }
        #expect(state.candidates.map(\.myReaction) == [.like, .dislike])
        #expect(state.candidates.last?.dislikeCount == 1)
        await reloading?.value
    }

    @Test
    func finishReactions_서버값으로다시읽는다() async {
        let candidates = stub(Self.partlyReactedList)
        let viewModel = makeViewModel(candidates: candidates)
        await viewModel.load()
        await candidates.setFetchCandidatesResult(.success(.fixture(candidates: [])))

        await viewModel.finishReactions()?.value

        guard case let .loaded(state, _) = viewModel.state else {
            Issue.record("상세가 loaded 가 아니다")
            return
        }
        #expect(state.candidates.isEmpty)
    }

    @Test
    func finishReactions_다시읽기실패_알린다() async {
        let candidates = stub(Self.partlyReactedList)
        let viewModel = makeViewModel(candidates: candidates)
        await viewModel.load()
        await candidates.setFetchCandidatesResult(.failure(.unavailable))

        await viewModel.finishReactions()?.value

        #expect(viewModel.failure == .unavailable)
    }

    private func stub(_ list: PlaceCandidateList) -> StubCandidateRepository {
        StubCandidateRepository(fetchCandidatesResult: .success(list))
    }

    private func makeViewModel(
        detail: TripDetail = .fixture(myRole: .companion),
        candidates: StubCandidateRepository
    ) -> TripDetailViewModel {
        TripDetailViewModel(
            id: detail.id,
            tripRepository: StubTripRepository(fetchTripResult: .success(detail)),
            candidateRepository: candidates,
            scheduleRepository: StubScheduleRepository(),
            onClosed: {}
        )
    }
}
