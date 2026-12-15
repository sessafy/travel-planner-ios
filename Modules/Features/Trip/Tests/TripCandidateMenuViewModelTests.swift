//
//  TripCandidateMenuViewModelTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

/// 후보 행 "…" 팝업(디자인 최종 3.4)의 제목.
@MainActor
@Suite("TripCandidateMenuViewModel")
struct TripCandidateMenuViewModelTests {
    private let tripID = TripID(TripFixtureValue.trip)
    private let candidateID = PlaceCandidateID(TripFixtureValue.candidate)

    @Test
    func load_후보있음_제목은장소명() async {
        let list = PlaceCandidateList.fixture(candidates: [.fixture(name: "안목해변 카페거리")])
        let viewModel = makeViewModel(StubCandidateRepository(fetchCandidatesResult: .success(list)))

        await viewModel.load()

        #expect(viewModel.title == "안목해변 카페거리")
    }

    @Test
    func load_읽기실패_이름없이묻는다() async {
        let viewModel = makeViewModel(StubCandidateRepository(fetchCandidatesResult: .failure(.unavailable)))

        await viewModel.load()

        #expect(viewModel.title == "이 여행지")
    }

    @Test
    func load_읽는중취소_결과를버리고이름없이묻는다() async {
        let list = PlaceCandidateList.fixture(candidates: [.fixture(name: "안목해변 카페거리")])
        let candidates = StubCandidateRepository(fetchCandidatesResult: .success(list))
        await candidates.holdNextFetch()
        let viewModel = makeViewModel(candidates)

        let task = Task { await viewModel.load() }
        await candidates.waitForCalls(count: 1)
        task.cancel()
        await candidates.releaseHeldFetches()
        await task.value

        #expect(viewModel.title == "이 여행지")
    }

    private func makeViewModel(_ candidates: StubCandidateRepository) -> TripCandidateMenuViewModel {
        TripCandidateMenuViewModel(tripID: tripID, candidateID: candidateID, candidateRepository: candidates)
    }
}
