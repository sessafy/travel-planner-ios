//
//  TripScheduleItemRemoveViewModelTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

@MainActor
@Suite("TripScheduleItemRemoveViewModel")
struct TripScheduleItemRemoveViewModelTests {
    private let tripID = TripID(TripFixtureValue.trip)
    private let itemID = ScheduleItemID(TripFixtureValue.scheduleItem)

    @Test
    func remove_성공_onRemoved를한번부른다() async {
        var removedCount = 0
        let schedules = StubScheduleRepository()
        let viewModel = makeViewModel(schedules) { removedCount += 1 }

        await viewModel.remove()

        #expect(await schedules.calls == [.removeScheduleItem(tripID, itemID)])
        #expect(removedCount == 1)
    }

    @Test
    func remove_실패_failure를올리고onRemoved를부르지않는다() async {
        var removedCount = 0
        let schedules = StubScheduleRepository(removeScheduleItemResult: .failure(.scheduleItemNotFound))
        let viewModel = makeViewModel(schedules) { removedCount += 1 }

        await viewModel.remove()

        #expect(viewModel.failure == .scheduleItemNotFound)
        #expect(removedCount == 0)
        #expect(!viewModel.isRemoving)
    }

    @Test
    func dismissFailure_이미빠진항목_onRemoved를부른다() async {
        var removedCount = 0
        let schedules = StubScheduleRepository(removeScheduleItemResult: .failure(.scheduleItemNotFound))
        let viewModel = makeViewModel(schedules) { removedCount += 1 }
        await viewModel.remove()

        viewModel.dismissFailure()

        #expect(viewModel.failure == nil)
        #expect(removedCount == 1)
    }

    @Test
    func dismissFailure_다른실패_onRemoved를부르지않는다() async {
        var removedCount = 0
        let schedules = StubScheduleRepository(removeScheduleItemResult: .failure(.unavailable))
        let viewModel = makeViewModel(schedules) { removedCount += 1 }
        await viewModel.remove()

        viewModel.dismissFailure()

        #expect(viewModel.failure == nil)
        #expect(removedCount == 0)
    }

    @Test
    func remove_진행중_다시부르면무시한다() async {
        let schedules = StubScheduleRepository()
        let viewModel = makeViewModel(schedules)
        await schedules.holdNextWrite()
        let first = Task { await viewModel.remove() }
        await schedules.waitForCalls(count: 1)

        await viewModel.remove()
        await schedules.releaseHeldWrites()
        await first.value

        #expect(await schedules.calls == [.removeScheduleItem(tripID, itemID)])
    }

    @Test
    func title_받침있는이름_을을붙인다() {
        #expect(TripScheduleItemRemovePopup.title(for: "중앙시장") == "중앙시장을 일정에서 뺄까요?")
    }

    @Test
    func title_받침없는이름_를을붙인다() {
        #expect(TripScheduleItemRemovePopup.title(for: "안목해변 카페") == "안목해변 카페를 일정에서 뺄까요?")
    }

    @Test(arguments: ["", "  ", "\n\t"])
    func title_빈이름_이름없는문구(name: String) {
        #expect(TripScheduleItemRemovePopup.title(for: name) == "이 장소를 일정에서 뺄까요?")
    }

    private func makeViewModel(
        _ schedules: StubScheduleRepository,
        onRemoved: @escaping () -> Void = {}
    ) -> TripScheduleItemRemoveViewModel {
        TripScheduleItemRemoveViewModel(
            tripID: tripID,
            itemID: itemID,
            scheduleRepository: schedules,
            onRemoved: onRemoved
        )
    }
}
