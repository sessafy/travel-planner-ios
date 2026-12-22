//
//  TripCandidateReactionViewModelTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

@MainActor
@Suite("TripCandidateReactionViewModel")
struct TripCandidateReactionViewModelTests {
    private let tripID = TripID(TripFixtureValue.trip)
    private let firstID = PlaceCandidateID(TripFixtureValue.candidate)

    @Test
    func load_성공_여행이름과첫카드() async {
        let viewModel = makeViewModel(StubCandidateRepository())

        await viewModel.load()

        #expect(viewModel.state == .loaded)
        #expect(viewModel.title == TripDetail.fixture().title)
        #expect(viewModel.session.current?.id == PlaceCandidateID(TripFixtureValue.candidate))
    }

    @Test
    func load_이미읽음_진행을두고다시읽지않음() async {
        let candidates = StubCandidateRepository()
        let viewModel = makeViewModel(candidates)
        await viewModel.load()
        await viewModel.react(.like)?.value

        await viewModel.load()

        #expect(viewModel.session.position == 2)
        #expect(await candidates.calls.count { $0 == .fetchCandidates(tripID, .added) } == 1)
    }

    @Test
    func load_후보읽기실패_failed() async {
        let viewModel = makeViewModel(StubCandidateRepository(fetchCandidatesResult: .failure(.notFound)))

        await viewModel.load()

        #expect(viewModel.state == .failed(.notFound))
    }

    @Test
    func load_후보없음_바로완료() async {
        let list = PlaceCandidateList.fixture(candidates: [])
        let viewModel = makeViewModel(StubCandidateRepository(fetchCandidatesResult: .success(list)))

        await viewModel.load()

        #expect(viewModel.session.isFinished)
    }

    @Test
    func react_저장이끝나기전_바로다음카드() async {
        let candidates = StubCandidateRepository()
        let viewModel = makeViewModel(candidates)
        await viewModel.load()
        await candidates.holdNextReaction()

        let saving = viewModel.react(.like)

        #expect(viewModel.session.position == 2)
        #expect(viewModel.session.reactions[firstID] == .like)
        // 붙잡힌 저장을 놓아 Task 를 끝낸다.
        await candidates.waitForCalls(count: 2)
        await candidates.releaseHeldReactions()
        await saving?.value
    }

    @Test
    func react_성공_서버에저장() async {
        let candidates = StubCandidateRepository()
        let viewModel = makeViewModel(candidates)
        await viewModel.load()

        await viewModel.react(.like)?.value

        #expect(await candidates.calls.last == .setReaction(tripID, firstID, .like))
        #expect(viewModel.failure == nil)
    }

    @Test
    func react_실패_반응을되돌리고알림() async {
        let viewModel = makeViewModel(StubCandidateRepository(setReactionResult: .failure(.unavailable)))
        await viewModel.load()

        await viewModel.react(.like)?.value

        #expect(viewModel.failure == .unavailable)
        #expect(viewModel.session.reactions[firstID] == nil)
        #expect(viewModel.session.position == 1)
    }

    @Test
    func react_마지막카드저장실패_완료에서그카드로돌아감() async {
        let candidates = StubCandidateRepository()
        let viewModel = makeViewModel(candidates)
        await viewModel.load()
        await viewModel.react(.like)?.value
        await candidates.setSetReactionResult(.failure(.unavailable))

        await viewModel.react(.like)?.value

        #expect(!viewModel.session.isFinished)
        #expect(viewModel.session.current?.id == PlaceCandidateID(TripFixtureValue.secondCandidate))
    }

    @Test
    func react_마지막카드뒤_완료() async {
        let viewModel = makeViewModel(StubCandidateRepository())
        await viewModel.load()

        viewModel.react(.like)
        viewModel.react(.dislike)

        #expect(viewModel.session.isFinished)
    }

    @Test
    func loadStatus_현황을통계에쓴다() async {
        let status = ReactionStatus.fixture(memberCount: 3, respondedMemberCount: 2)
        let viewModel = makeViewModel(StubCandidateRepository(fetchReactionStatusResult: .success(status)))
        await viewModel.load()

        await viewModel.loadStatus()

        #expect(viewModel.tally.respondedMemberCount == 2)
        #expect(viewModel.tally.memberCount == 3)
    }

    private func makeViewModel(_ candidates: StubCandidateRepository) -> TripCandidateReactionViewModel {
        TripCandidateReactionViewModel(
            tripID: tripID,
            tripRepository: StubTripRepository(),
            candidateRepository: candidates
        )
    }
}
