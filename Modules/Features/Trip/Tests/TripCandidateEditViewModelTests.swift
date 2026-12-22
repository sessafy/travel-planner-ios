//
//  TripCandidateEditViewModelTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

/// 여행지 수정 팝업(디자인 최종 3.5).
@MainActor
@Suite("TripCandidateEditViewModel")
struct TripCandidateEditViewModelTests {
    private let tripID = TripID(TripFixtureValue.trip)
    private let candidateID = PlaceCandidateID(TripFixtureValue.candidate)

    @Test
    func load_후보있음_입력칸을채운다() async {
        let list = PlaceCandidateList.fixture(candidates: [
            .fixture(name: "경포해변", address: "강원 강릉시 강문동", memo: "해 질 때"),
        ])
        let viewModel = makeViewModel(StubCandidateRepository(fetchCandidatesResult: .success(list)))

        await viewModel.load()

        #expect(viewModel.state == .loaded)
        #expect([viewModel.name, viewModel.address, viewModel.memo] == ["경포해변", "강원 강릉시 강문동", "해 질 때"])
    }

    @Test
    func load_주소메모없음_빈칸() async {
        let list = PlaceCandidateList.fixture(candidates: [.fixture(address: nil, memo: nil)])
        let viewModel = makeViewModel(StubCandidateRepository(fetchCandidatesResult: .success(list)))

        await viewModel.load()

        #expect([viewModel.address, viewModel.memo] == ["", ""])
    }

    @Test
    func load_후보없음_candidateNotFound로실패() async {
        let list = PlaceCandidateList.fixture(candidates: [])
        let viewModel = makeViewModel(StubCandidateRepository(fetchCandidatesResult: .success(list)))

        await viewModel.load()

        #expect(viewModel.state == .failed(.candidateNotFound))
    }

    @Test
    func load_목록읽기실패_failed() async {
        let viewModel = makeViewModel(StubCandidateRepository(fetchCandidatesResult: .failure(.unavailable)))

        await viewModel.load()

        #expect(viewModel.state == .failed(.unavailable))
    }

    @Test
    func load_읽는중취소후실패_실패를그리지않음() async {
        let candidates = StubCandidateRepository(fetchCandidatesResult: .failure(.unavailable))
        await candidates.holdNextFetch()
        let viewModel = makeViewModel(candidates)

        let task = Task { await viewModel.load() }
        await candidates.waitForCalls(count: 1)
        task.cancel()
        await candidates.releaseHeldFetches()
        await task.value

        #expect(viewModel.state == .loading)
    }

    @Test
    func load_읽는중취소후성공_입력칸을채우지않음() async {
        let list = PlaceCandidateList.fixture(candidates: [.fixture(name: "강릉 중앙시장")])
        let candidates = StubCandidateRepository(fetchCandidatesResult: .success(list))
        await candidates.holdNextFetch()
        let viewModel = makeViewModel(candidates)

        let task = Task { await viewModel.load() }
        await candidates.waitForCalls(count: 1)
        task.cancel()
        await candidates.releaseHeldFetches()
        await task.value

        #expect(viewModel.state == .loading)
        #expect(viewModel.name.isEmpty)
    }

    @Test
    func canSave_읽기전_false() {
        let viewModel = makeViewModel(StubCandidateRepository())
        viewModel.name = "경포해변"

        #expect(!viewModel.canSave)
    }

    @Test
    func canSave_주소가최대길이초과_false() async {
        let viewModel = makeViewModel(StubCandidateRepository())
        await viewModel.load()

        viewModel.address = String(repeating: "가", count: TripPlaceRule.maximumAddressLength + 1)

        #expect(!viewModel.canSave)
    }

    @Test
    func canSave_장소명공백_false() async {
        let viewModel = makeViewModel(StubCandidateRepository())
        await viewModel.load()

        viewModel.name = "  "

        #expect(!viewModel.canSave)
    }

    @Test
    func save_성공_고친값을보내고onSaved() async {
        var savedCount = 0
        let candidates = StubCandidateRepository()
        let viewModel = makeViewModel(candidates) { savedCount += 1 }
        await viewModel.load()
        viewModel.name = "주문진 수산시장"
        viewModel.address = ""
        viewModel.memo = "회 먹기"

        await viewModel.save()

        let draft = PlaceCandidateDraft(name: "주문진 수산시장", address: "", memo: "회 먹기")
        #expect(await candidates.calls.last == .updateCandidate(tripID, candidateID, draft))
        #expect(savedCount == 1)
    }

    @Test
    func save_실패_알림하고onSaved안부름() async {
        var savedCount = 0
        let candidates = StubCandidateRepository(updateCandidateResult: .failure(.alreadyConfirmed))
        let viewModel = makeViewModel(candidates) { savedCount += 1 }
        await viewModel.load()

        await viewModel.save()

        #expect(viewModel.failure == .alreadyConfirmed)
        #expect(savedCount == 0)
    }

    private func makeViewModel(
        _ candidates: StubCandidateRepository,
        onSaved: @escaping () -> Void = {}
    ) -> TripCandidateEditViewModel {
        TripCandidateEditViewModel(
            tripID: tripID,
            candidateID: candidateID,
            candidateRepository: candidates,
            onSaved: onSaved
        )
    }
}
