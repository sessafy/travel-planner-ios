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
        viewModel.advance(.like)

        await viewModel.load()

        #expect(viewModel.session.position == 2)
        #expect(await candidates.calls == [.fetchCandidates(tripID, .added)])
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
    func save_성공_저장하고true() async {
        let candidates = StubCandidateRepository()
        let viewModel = makeViewModel(candidates)
        await viewModel.load()

        let saved = await viewModel.save(.like)

        #expect(saved)
        let candidateID = PlaceCandidateID(TripFixtureValue.candidate)
        #expect(await candidates.calls.last == .setReaction(tripID, candidateID, .like))
    }

    @Test
    func saveAndAdvance_성공_다음카드() async {
        let viewModel = makeViewModel(StubCandidateRepository())
        await viewModel.load()

        if await viewModel.save(.like) {
            viewModel.advance(.like)
        }

        #expect(viewModel.session.position == 2)
    }

    @Test
    func save_실패_false이고알림() async {
        let candidates = StubCandidateRepository(setReactionResult: .failure(.alreadyConfirmed))
        let viewModel = makeViewModel(candidates)
        await viewModel.load()

        let saved = await viewModel.save(.like)

        #expect(!saved)
        #expect(viewModel.failure == .alreadyConfirmed)
        #expect(viewModel.session.position == 1)
    }

    @Test
    func advance_마지막카드뒤_완료() async {
        let viewModel = makeViewModel(StubCandidateRepository())
        await viewModel.load()

        viewModel.advance(.like)
        viewModel.advance(.dislike)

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
