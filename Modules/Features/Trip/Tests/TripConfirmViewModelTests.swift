//
//  TripConfirmViewModelTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

/// 일정 확정 확인 시트(결정 S6).
@MainActor
@Suite("TripConfirmViewModel")
struct TripConfirmViewModelTests {
    private let tripID = TripID(TripFixtureValue.trip)

    @Test
    func load_날짜별장소수() async {
        let viewModel = makeViewModel()

        await viewModel.load()

        #expect(viewModel.days.map(\.places.count) == [2, 0, 0])
    }

    @Test
    func load_미응답인원_멤버수에서응답수를뺀다() async {
        let status = ReactionStatus.fixture(memberCount: 4, respondedMemberCount: 1)
        let viewModel = makeViewModel(candidates: StubCandidateRepository(fetchReactionStatusResult: .success(status)))

        await viewModel.load()

        #expect(viewModel.unrespondedCount == 3)
    }

    @Test
    func load_현황읽기실패_failed() async {
        let candidates = StubCandidateRepository(fetchReactionStatusResult: .failure(.unavailable))
        let viewModel = makeViewModel(candidates: candidates)

        await viewModel.load()

        #expect(viewModel.state == .failed(.unavailable))
    }

    @Test
    func canConfirm_모든날이빔_확정불가() async {
        let viewModel = makeViewModel(schedules: StubScheduleRepository(fetchScheduleResult: .success(.emptyFixture)))

        await viewModel.load()

        #expect(viewModel.isScheduleEmpty)
        #expect(!viewModel.canConfirm)
    }

    @Test
    func confirm_모든날이빔_요청하지않음() async {
        let schedules = StubScheduleRepository(fetchScheduleResult: .success(.emptyFixture))
        let viewModel = makeViewModel(schedules: schedules)
        await viewModel.load()

        await viewModel.confirm()

        #expect(await schedules.calls == [.fetchSchedule(tripID)])
    }

    @Test
    func confirm_성공_onConfirmed() async {
        let schedules = StubScheduleRepository()
        var confirmedCount = 0
        let viewModel = makeViewModel(schedules: schedules, onConfirmed: { confirmedCount += 1 })
        await viewModel.load()

        await viewModel.confirm()

        #expect(await schedules.calls.last == .confirmTrip(tripID))
        #expect(confirmedCount == 1)
    }

    @Test("확정 409 는 시트 안 알림이고 완료 화면을 띄우지 않는다", arguments: [
        TripError.scheduleEmpty, .notEnoughMembers, .alreadyConfirmed,
    ])
    func confirm_충돌_알림(error: TripError) async {
        var confirmedCount = 0
        let viewModel = makeViewModel(
            schedules: StubScheduleRepository(confirmTripResult: .failure(error)),
            onConfirmed: { confirmedCount += 1 }
        )
        await viewModel.load()

        await viewModel.confirm()

        #expect(viewModel.failure == error)
        #expect(confirmedCount == 0)
    }

    @Test
    func confirm_진행중두번_한번만요청() async {
        let schedules = StubScheduleRepository()
        let viewModel = makeViewModel(schedules: schedules)
        await viewModel.load()
        await schedules.holdNextWrite()

        let confirming = Task { await viewModel.confirm() }
        await schedules.waitForCalls(count: 2)
        await viewModel.confirm()
        await schedules.releaseHeldWrites()
        await confirming.value

        #expect(await schedules.calls == [.fetchSchedule(tripID), .confirmTrip(tripID)])
    }

    private func makeViewModel(
        schedules: StubScheduleRepository = StubScheduleRepository(),
        candidates: StubCandidateRepository = StubCandidateRepository(),
        onConfirmed: @escaping () -> Void = {}
    ) -> TripConfirmViewModel {
        TripConfirmViewModel(
            tripID: tripID,
            scheduleRepository: schedules,
            candidateRepository: candidates,
            onConfirmed: onConfirmed
        )
    }
}
