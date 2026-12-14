//
//  TripCandidateDeleteViewModelTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

@MainActor
@Suite("TripCandidateDeleteViewModel")
struct TripCandidateDeleteViewModelTests {
    private let tripID = TripID(TripFixtureValue.trip)
    private let candidateID = PlaceCandidateID(TripFixtureValue.candidate)

    @Test
    func load_후보있음_요약값을채운다() async throws {
        let list = PlaceCandidateList.fixture(candidates: [
            .fixture(likeCount: 2, dislikeCount: 1, scheduledDays: [1, 3]),
        ])
        let viewModel = makeViewModel(StubCandidateRepository(fetchCandidatesResult: .success(list)))

        await viewModel.load()

        let candidate = try #require(viewModel.candidate)
        #expect(candidate.scheduledDays == [1, 3])
        #expect(candidate.likeCount + candidate.dislikeCount == 3)
    }

    @Test
    func load_후보없음_nil() async {
        let list = PlaceCandidateList.fixture(candidates: [])
        let viewModel = makeViewModel(StubCandidateRepository(fetchCandidatesResult: .success(list)))

        await viewModel.load()

        #expect(viewModel.candidate == nil)
    }

    @Test
    func load_후보읽기실패_nil이고삭제할수있음() async {
        let candidates = StubCandidateRepository(fetchCandidatesResult: .failure(.unavailable))
        let viewModel = makeViewModel(candidates)

        await viewModel.load()
        await viewModel.delete()

        #expect(viewModel.candidate == nil)
        #expect(await candidates.calls.last == .deleteCandidate(tripID, candidateID))
    }

    @Test
    func delete_성공_삭제하고onDeleted() async {
        var deletedCount = 0
        let candidates = StubCandidateRepository()
        let viewModel = makeViewModel(candidates) { deletedCount += 1 }

        await viewModel.delete()

        #expect(await candidates.calls == [.deleteCandidate(tripID, candidateID)])
        #expect(deletedCount == 1)
    }

    @Test
    func delete_실패_알림하고onDeleted안부름() async {
        var deletedCount = 0
        let candidates = StubCandidateRepository(deleteCandidateResult: .failure(.notPlanner))
        let viewModel = makeViewModel(candidates) { deletedCount += 1 }

        await viewModel.delete()

        #expect(viewModel.failure == .notPlanner)
        #expect(deletedCount == 0)
        #expect(!viewModel.isDeleting)
    }

    private func makeViewModel(
        _ candidates: StubCandidateRepository,
        onDeleted: @escaping () -> Void = {}
    ) -> TripCandidateDeleteViewModel {
        TripCandidateDeleteViewModel(
            tripID: tripID,
            candidateID: candidateID,
            candidateRepository: candidates,
            onDeleted: onDeleted
        )
    }
}
