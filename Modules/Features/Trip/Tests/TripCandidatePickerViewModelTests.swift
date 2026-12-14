//
//  TripCandidatePickerViewModelTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

/// 일정에 넣을 후보 선택(결정 S5).
@MainActor
@Suite("TripCandidatePickerViewModel")
struct TripCandidatePickerViewModelTests {
    private let tripID = TripID(TripFixtureValue.trip)
    private let first = PlaceCandidateID(TripFixtureValue.candidate)
    private let second = PlaceCandidateID(TripFixtureValue.secondCandidate)

    /// 첫 후보는 1일차에 이미 있다.
    private let candidates = StubCandidateRepository(fetchCandidatesResult: .success(.fixture(candidates: [
        .fixture(scheduledDays: [1]),
        .fixture(id: PlaceCandidateID(TripFixtureValue.secondCandidate), name: "안목해변 카페거리"),
    ])))

    @Test
    func load_후보를반응순으로읽는다() async {
        let viewModel = makeViewModel()

        await viewModel.load()

        #expect(await candidates.calls == [.fetchCandidates(tripID, .reaction)])
        #expect(viewModel.candidates.map(\.id) == [first, second])
    }

    @Test
    func load_일정에서그날날짜를찾는다() async {
        let viewModel = makeViewModel(day: 2)
        #expect(viewModel.dateText == nil)

        await viewModel.load()

        #expect(viewModel.state == .loaded)
        #expect(viewModel.title == "둘째 날")
        #expect(viewModel.dateText == "12.28")
    }

    @Test
    func load_일정에없는날_날짜없음() async {
        let viewModel = makeViewModel(day: 4)

        await viewModel.load()

        #expect(viewModel.state == .loaded)
        #expect(viewModel.dateText == nil)
    }

    @Test
    func load_후보없음_loaded이고목록비어있음() async {
        let empty = StubCandidateRepository(fetchCandidatesResult: .success(.fixture(candidates: [])))
        let viewModel = makeViewModel(candidates: empty)

        await viewModel.load()

        // 시트가 빈 상태 안내(결정 Q20)를 그리는 조합이다.
        #expect(viewModel.state == .loaded)
        #expect(viewModel.candidates.isEmpty)
    }

    @Test
    func load_일정읽기실패_날짜없이목록을그린다() async {
        let viewModel = makeViewModel(
            day: 2,
            schedules: StubScheduleRepository(fetchScheduleResult: .failure(.unavailable))
        )

        await viewModel.load()

        #expect(viewModel.state == .loaded)
        #expect(viewModel.candidates.map(\.id) == [first, second])
        #expect(viewModel.dateText == nil)
    }

    @Test
    func load_후보읽기실패_failed() async {
        let viewModel = makeViewModel(
            candidates: StubCandidateRepository(fetchCandidatesResult: .failure(.notFound))
        )

        await viewModel.load()

        #expect(viewModel.state == .failed(.notFound))
    }

    @Test
    func setSelected_그날있는후보_고를수없음() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        viewModel.setSelected(true, candidateID: first)

        #expect(viewModel.selectedIDs.isEmpty)
    }

    @Test
    func setSelected_다른날에만있는후보_고를수있음() async {
        let viewModel = makeViewModel(day: 2)
        await viewModel.load()

        viewModel.setSelected(true, candidateID: first)

        #expect(viewModel.selectedIDs == [first])
    }

    @Test
    func add_고른후보를목록순서로그날에넣고_onAdded() async {
        let schedules = StubScheduleRepository()
        var addedCount = 0
        let viewModel = makeViewModel(day: 2, schedules: schedules, onAdded: { addedCount += 1 })
        await viewModel.load()
        viewModel.setSelected(true, candidateID: second)
        viewModel.setSelected(true, candidateID: first)

        await viewModel.add()

        #expect(await schedules.calls.last == .addScheduleItems(tripID, day: 2, [first, second]))
        #expect(addedCount == 1)
    }

    @Test
    func add_실패_알림을띄우고닫지않음() async {
        let schedules = StubScheduleRepository(addScheduleItemsResult: .failure(.alreadyConfirmed))
        var addedCount = 0
        let viewModel = makeViewModel(day: 2, schedules: schedules, onAdded: { addedCount += 1 })
        await viewModel.load()
        viewModel.setSelected(true, candidateID: second)

        await viewModel.add()

        #expect(viewModel.failure == .alreadyConfirmed)
        #expect(addedCount == 0)
    }

    @Test
    func add_진행중두번_한번만넣는다() async {
        let schedules = StubScheduleRepository()
        let viewModel = makeViewModel(day: 2, schedules: schedules)
        await viewModel.load()
        viewModel.setSelected(true, candidateID: second)
        await schedules.holdNextWrite()

        let adding = Task { await viewModel.add() }
        // 일정 읽기 하나 + 추가 하나.
        await schedules.waitForCalls(count: 2)
        await viewModel.add()
        await schedules.releaseHeldWrites()
        await adding.value

        #expect(await schedules.calls.count == 2)
    }

    private func makeViewModel(
        day: Int = 1,
        candidates: StubCandidateRepository? = nil,
        schedules: StubScheduleRepository = StubScheduleRepository(),
        onAdded: @escaping () -> Void = {}
    ) -> TripCandidatePickerViewModel {
        TripCandidatePickerViewModel(
            tripID: tripID,
            day: day,
            candidateRepository: candidates ?? self.candidates,
            scheduleRepository: schedules,
            onAdded: onAdded
        )
    }
}
