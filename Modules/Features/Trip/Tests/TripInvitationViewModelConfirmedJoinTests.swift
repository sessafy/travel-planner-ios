//
//  TripInvitationViewModelConfirmedJoinTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

/// 확정된 여행에 참여한 뒤의 읽기 전용 일정(결정 S10).
@MainActor
@Suite("TripInvitationViewModel 확정 여행 참여")
struct TripInvitationViewModelConfirmedJoinTests {
    private let code = "K7Q2MX"

    @Test
    func join_확정된여행_읽기전용일정으로바뀜() async {
        let detail = TripDetail.fixture(phase: .confirmed, myRole: .companion)
        let viewModel = makeViewModel(StubInvitationRepository(joinResult: .success(detail)))
        await viewModel.load()

        let result = await viewModel.join()

        #expect(result == .confirmed)
        #expect(viewModel.state == .joinedConfirmed(TripCompanionScheduleViewState(
            detail: detail,
            schedule: .fixture(),
            calendar: TripCalendar.seoul
        )))
    }

    @Test
    func join_확정된여행_참여한여행의일정을읽는다() async {
        let detail = TripDetail.fixture(phase: .confirmed, myRole: .companion)
        let schedules = StubScheduleRepository()
        let viewModel = makeViewModel(StubInvitationRepository(joinResult: .success(detail)), schedules: schedules)
        await viewModel.load()

        _ = await viewModel.join()

        #expect(await schedules.calls == [.fetchSchedule(detail.id)])
    }

    @Test
    func join_확정된여행일정읽는중_빈일정화면이고참여중아님() async {
        let detail = TripDetail.fixture(phase: .confirmed, myRole: .companion)
        let schedules = StubScheduleRepository()
        let viewModel = makeViewModel(StubInvitationRepository(joinResult: .success(detail)), schedules: schedules)
        await viewModel.load()
        await schedules.holdNextFetch()

        let joining = Task { await viewModel.join() }
        await schedules.waitForCalls(count: 1)

        #expect(!viewModel.isJoining)
        #expect(viewModel.state == .joinedConfirmed(TripCompanionScheduleViewState(
            detail: detail,
            schedule: nil,
            calendar: TripCalendar.seoul
        )))
        await schedules.releaseHeldFetches()
        _ = await joining.value
    }

    @Test
    func join_확정된여행일정읽기실패_빈일정과알림() async {
        let detail = TripDetail.fixture(phase: .confirmed, myRole: .companion)
        let schedules = StubScheduleRepository(fetchScheduleResult: .failure(.unavailable))
        let viewModel = makeViewModel(StubInvitationRepository(joinResult: .success(detail)), schedules: schedules)
        await viewModel.load()

        let result = await viewModel.join()

        #expect(result == .confirmed)
        #expect(viewModel.scheduleFailure == .unavailable)
        #expect(viewModel.state == .joinedConfirmed(TripCompanionScheduleViewState(
            detail: detail,
            schedule: nil,
            calendar: TripCalendar.seoul
        )))
    }

    @Test
    func join_의견받는중_일정을읽지않는다() async {
        let schedules = StubScheduleRepository()
        let viewModel = makeViewModel(StubInvitationRepository(), schedules: schedules)
        await viewModel.load()

        _ = await viewModel.join()

        #expect(await schedules.calls.isEmpty)
    }

    private func makeViewModel(
        _ repository: StubInvitationRepository,
        schedules: StubScheduleRepository = StubScheduleRepository()
    ) -> TripInvitationViewModel {
        TripInvitationViewModel(
            code: code,
            invitationRepository: repository,
            tripRepository: StubTripRepository(fetchTripResult: .failure(.notFound)),
            scheduleRepository: schedules,
            calendar: TripCalendar.seoul
        )
    }
}
