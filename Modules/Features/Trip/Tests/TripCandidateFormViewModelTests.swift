//
//  TripCandidateFormViewModelTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

@MainActor
@Suite("TripCandidateFormViewModel")
struct TripCandidateFormViewModelTests {
    private let tripID = TripID(TripFixtureValue.trip)

    @Test
    func submit_같은이름있음_duplicate로바꾸고추가안함() async {
        let candidates = StubCandidateRepository()
        let viewModel = makeViewModel(candidates)
        await viewModel.load()
        viewModel.name = "강릉중앙시장!"

        await viewModel.submit()

        #expect(viewModel.state == .duplicate(TripCandidate(.fixture(), group: nil)))
        #expect(await candidates.calls == [.fetchCandidates(tripID, .added)])
    }

    @Test
    func confirmDuplicate_입력값그대로추가() async {
        let candidates = StubCandidateRepository()
        let viewModel = makeViewModel(candidates)
        await viewModel.load()
        viewModel.name = "강릉 중앙시장"
        viewModel.address = "금성로"
        await viewModel.submit()

        await viewModel.confirmDuplicate()

        let draft = PlaceCandidateDraft(name: "강릉 중앙시장", address: "금성로", memo: "")
        #expect(await candidates.calls.last == .addCandidate(tripID, draft))
    }

    @Test
    func cancelDuplicate_입력으로돌아감() async {
        let viewModel = makeViewModel(StubCandidateRepository())
        await viewModel.load()
        viewModel.name = "강릉 중앙시장"
        await viewModel.submit()

        viewModel.cancelDuplicate()

        #expect(viewModel.state == .editing)
    }

    @Test
    func submit_다른이름_바로추가하고onAdded() async {
        var addedCount = 0
        let candidates = StubCandidateRepository()
        let viewModel = makeViewModel(candidates) { addedCount += 1 }
        await viewModel.load()
        viewModel.name = "경포해변"

        await viewModel.submit()

        #expect(addedCount == 1)
        #expect(await candidates.calls.last == .addCandidate(tripID, PlaceCandidateDraft(
            name: "경포해변",
            address: "",
            memo: ""
        )))
    }

    @Test
    func canSubmit_메모가최대길이초과_제출불가() async {
        let viewModel = makeViewModel(StubCandidateRepository())
        await viewModel.load()
        viewModel.name = "경포해변"
        viewModel.memo = String(repeating: "가", count: TripPlaceRule.maximumMemoLength + 1)

        #expect(!viewModel.canSubmit)
    }

    @Test
    func canSubmit_이름공백뿐_제출불가() async {
        let viewModel = makeViewModel(StubCandidateRepository())
        await viewModel.load()
        viewModel.name = "   "

        #expect(!viewModel.canSubmit)
    }

    @Test
    func canSubmit_기존후보읽기전_제출불가() {
        let viewModel = makeViewModel(StubCandidateRepository())
        viewModel.name = "강릉 중앙시장"

        #expect(!viewModel.canSubmit)
    }

    @Test
    func submit_기존후보읽기전_추가하지않음() async {
        let candidates = StubCandidateRepository()
        let viewModel = makeViewModel(candidates)
        viewModel.name = "강릉 중앙시장"

        await viewModel.submit()

        #expect(await candidates.calls.isEmpty)
    }

    @Test
    func confirmDuplicate_보내는중두번_한번만추가() async {
        let candidates = StubCandidateRepository()
        let viewModel = makeViewModel(candidates)
        await viewModel.load()
        viewModel.name = "강릉 중앙시장"
        await viewModel.submit()
        await candidates.holdNextAdd()
        let first = Task { await viewModel.confirmDuplicate() }
        await candidates.waitForCalls(count: 2)

        await viewModel.confirmDuplicate()
        await candidates.releaseHeldAdds()
        await first.value

        let draft = PlaceCandidateDraft(name: "강릉 중앙시장", address: "", memo: "")
        #expect(await candidates.calls.count { $0 == .addCandidate(tripID, draft) } == 1)
    }

    @Test
    func submit_기존후보읽기실패_확인없이추가() async {
        var addedCount = 0
        let candidates = StubCandidateRepository(fetchCandidatesResult: .failure(.unavailable))
        let viewModel = makeViewModel(candidates) { addedCount += 1 }
        await viewModel.load()
        viewModel.name = "강릉 중앙시장"

        await viewModel.submit()

        #expect(addedCount == 1)
    }

    @Test
    func submit_추가실패_알림하고입력유지() async {
        var addedCount = 0
        let candidates = StubCandidateRepository(addCandidateResult: .failure(.alreadyConfirmed))
        let viewModel = makeViewModel(candidates) { addedCount += 1 }
        await viewModel.load()
        viewModel.name = "경포해변"

        await viewModel.submit()

        #expect(viewModel.failure == .alreadyConfirmed)
        #expect(viewModel.state == .editing)
        #expect(viewModel.name == "경포해변")
        #expect(addedCount == 0)
    }

    private func makeViewModel(
        _ candidates: StubCandidateRepository,
        onAdded: @escaping () -> Void = {}
    ) -> TripCandidateFormViewModel {
        TripCandidateFormViewModel(tripID: tripID, candidateRepository: candidates, onAdded: onAdded)
    }
}
