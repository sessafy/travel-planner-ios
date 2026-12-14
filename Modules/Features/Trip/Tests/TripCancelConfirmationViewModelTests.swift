//
//  TripCancelConfirmationViewModelTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

/// 확정 취소 확인 시트(결정 S8).
@MainActor
@Suite("TripCancelConfirmationViewModel")
struct TripCancelConfirmationViewModelTests {
    private let tripID = TripID(TripFixtureValue.trip)

    @Test
    func cancelConfirmation_성공_onCancelled() async {
        let schedules = StubScheduleRepository()
        var cancelledCount = 0
        let viewModel = TripCancelConfirmationViewModel(
            tripID: tripID,
            scheduleRepository: schedules,
            onCancelled: { cancelledCount += 1 }
        )

        await viewModel.cancelConfirmation()

        #expect(await schedules.calls == [.cancelConfirmation(tripID)])
        #expect(cancelledCount == 1)
    }

    @Test
    func cancelConfirmation_이미취소됨_알림을띄우고닫지않음() async {
        var cancelledCount = 0
        let viewModel = TripCancelConfirmationViewModel(
            tripID: tripID,
            scheduleRepository: StubScheduleRepository(cancelConfirmationResult: .failure(.notConfirmed)),
            onCancelled: { cancelledCount += 1 }
        )

        await viewModel.cancelConfirmation()

        #expect(viewModel.failure == .notConfirmed)
        #expect(cancelledCount == 0)
    }

    @Test
    func cancelConfirmation_진행중두번_한번만요청() async {
        let schedules = StubScheduleRepository()
        let viewModel = TripCancelConfirmationViewModel(tripID: tripID, scheduleRepository: schedules, onCancelled: {})
        await schedules.holdNextWrite()

        let cancelling = Task { await viewModel.cancelConfirmation() }
        await schedules.waitForCalls(count: 1)
        await viewModel.cancelConfirmation()
        await schedules.releaseHeldWrites()
        await cancelling.value

        #expect(await schedules.calls == [.cancelConfirmation(tripID)])
    }
}
