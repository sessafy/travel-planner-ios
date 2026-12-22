//
//  TripCandidateReactionSavingTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

/// 카드를 먼저 넘기고 뒤에서 하는 반응 저장의 순서·실패·닫기.
@MainActor
@Suite("TripCandidateReactionViewModel 반응 저장")
struct TripCandidateReactionSavingTests {
    private let tripID = TripID(TripFixtureValue.trip)
    private let firstID = PlaceCandidateID(TripFixtureValue.candidate)
    private let secondID = PlaceCandidateID(TripFixtureValue.secondCandidate)

    // MARK: 같은 후보를 다시 바꿈

    @Test
    func react_같은후보앞저장이진행중_끝날때까지보내지않음() async {
        let candidates = StubCandidateRepository()
        let viewModel = makeViewModel(candidates)
        await candidates.holdNextReaction()
        viewModel.react(.like)
        await candidates.waitForCalls(count: 1)

        viewModel.restart()
        let second = viewModel.react(.dislike)
        await letOtherTasksRun()

        #expect(await candidates.calls == [.setReaction(tripID, firstID, .like)])
        await candidates.releaseHeldReactions()
        await second?.value
        #expect(await candidates.calls.last == .setReaction(tripID, firstID, .dislike))
    }

    @Test
    func react_앞저장실패뒤저장성공_되돌리지않음() async {
        let candidates = StubCandidateRepository()
        let viewModel = makeViewModel(candidates)
        await candidates.holdNextReaction()
        viewModel.react(.like)
        await candidates.waitForCalls(count: 1)
        await candidates.holdNextReaction()
        viewModel.restart()
        let second = viewModel.react(.dislike)

        await candidates.setSetReactionResult(.failure(.unavailable))
        await candidates.releaseHeldReactions()
        await candidates.waitForCalls(count: 2)
        await candidates.setSetReactionResult(.success(.fixture()))
        await candidates.releaseHeldReactions()
        await second?.value

        #expect(viewModel.session.reactions[firstID] == .dislike)
        #expect(viewModel.session.current?.id == secondID)
        #expect(viewModel.failure == nil)
    }

    @Test
    func react_저장된반응을바꾸다실패_저장된값으로되돌림() async {
        let candidates = StubCandidateRepository()
        let viewModel = makeViewModel(candidates)
        await viewModel.react(.like)?.value
        await candidates.setSetReactionResult(.failure(.unavailable))
        viewModel.restart()

        await viewModel.react(.dislike)?.value

        #expect(viewModel.session.reactions[firstID] == .like)
    }

    // MARK: 다시 해도 안 되는 실패

    @Test
    func react_지워진후보_알리지않고뺀다() async {
        let viewModel = makeViewModel(
            StubCandidateRepository(setReactionResult: .failure(.candidateNotFound))
        )

        await viewModel.react(.like)?.value

        #expect(viewModel.failure == nil)
        #expect(viewModel.session.candidates.map(\.id) == [secondID])
        #expect(viewModel.session.current?.id == secondID)
    }

    @Test
    func react_확정된여행_알리고상세로갈수있음() async {
        let viewModel = makeViewModel(
            StubCandidateRepository(setReactionResult: .failure(.alreadyConfirmed))
        )
        #expect(!viewModel.canShowTrip)

        await viewModel.react(.like)?.value

        #expect(viewModel.failure == .alreadyConfirmed)
        #expect(viewModel.isTripConfirmed)
        #expect(viewModel.canShowTrip)
    }

    // MARK: 닫기

    @Test
    func canShowTrip_모두반응하고다시처음부터봐도_true() {
        let viewModel = makeViewModel(StubCandidateRepository())
        viewModel.react(.like)
        viewModel.react(.like)

        viewModel.restart()

        #expect(viewModel.canShowTrip)
    }

    @Test
    func prepareToClose_저장없음_바로true() async {
        let viewModel = makeViewModel(StubCandidateRepository())

        #expect(await viewModel.prepareToClose())
    }

    @Test
    func prepareToClose_저장중_끝날때까지기다리고반응을받지않음() async {
        let candidates = StubCandidateRepository()
        let viewModel = makeViewModel(candidates)
        await candidates.holdNextReaction()
        viewModel.react(.like)
        await candidates.waitForCalls(count: 1)

        let closing = Task { await viewModel.prepareToClose() }
        await letOtherTasksRun()

        #expect(viewModel.isClosing)
        #expect(viewModel.react(.like) == nil)
        await candidates.releaseHeldReactions()
        #expect(await closing.value)
        #expect(!viewModel.isClosing)
    }

    @Test
    func prepareToClose_저장실패_닫지않고알림() async {
        let candidates = StubCandidateRepository(setReactionResult: .failure(.unavailable))
        let viewModel = makeViewModel(candidates)
        viewModel.react(.like)

        let canClose = await viewModel.prepareToClose()

        #expect(!canClose)
        #expect(viewModel.failure == .unavailable)
    }

    @Test
    func loadStatus_저장중_저장이끝난뒤읽는다() async {
        let candidates = StubCandidateRepository()
        let viewModel = makeViewModel(candidates)
        await candidates.holdNextReaction()
        viewModel.react(.like)
        await candidates.waitForCalls(count: 1)

        let loading = Task { await viewModel.loadStatus() }
        await letOtherTasksRun()

        #expect(await candidates.calls == [.setReaction(tripID, firstID, .like)])
        await candidates.releaseHeldReactions()
        await loading.value
        #expect(await candidates.calls.last == .fetchReactionStatus(tripID))
    }

    /// 먼저 시작한 Task 가 멈추는 곳까지 갈 틈을 준다. 그동안 일어나면 안 되는 일을 확인할 때만 쓴다.
    private func letOtherTasksRun() async {
        for _ in 0 ..< TaskYield.count {
            await Task.yield()
        }
    }

    /// 반응하지 않은 후보 둘로 시작한다.
    private func makeViewModel(_ candidates: StubCandidateRepository) -> TripCandidateReactionViewModel {
        TripCandidateReactionViewModel(
            tripID: tripID,
            title: "",
            candidates: PlaceCandidateList.fixture().candidates.map { TripCandidate($0, group: nil) },
            tripRepository: StubTripRepository(),
            candidateRepository: candidates
        )
    }
}

private enum TaskYield {
    static let count = 100
}
