//
//  TripInvitationViewModelLeaveTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

/// 확정 여행에 참여한 뒤 읽기 전용 일정에서 여행을 나간다(35_7.8).
@MainActor
@Suite("TripInvitationViewModel 여행 나가기")
struct TripInvitationViewModelLeaveTests {
    private let code = "K7Q2MX"
    private let detail = TripDetail.fixture(phase: .confirmed, myRole: .companion)

    @Test
    func leave_확정여행참여후_참여한여행에서나간다() async {
        let trips = StubTripRepository(fetchTripResult: .failure(.notFound))
        let viewModel = await makeJoinedViewModel(trips: trips)

        let didLeave = await viewModel.leave()

        #expect(didLeave)
        #expect(await trips.calls == [.fetchTrip(detail.id), .leaveTrip(detail.id)])
        #expect(viewModel.leaveFailure == nil)
        // 모달이 닫히는 동안 버튼이 다시 켜지지 않는다.
        #expect(viewModel.isLeaving)
    }

    @Test
    func leave_진행중중복호출_한번만요청() async {
        let trips = StubTripRepository(fetchTripResult: .failure(.notFound))
        let viewModel = await makeJoinedViewModel(trips: trips)

        async let first = viewModel.leave()
        async let second = viewModel.leave()
        let results = await [first, second]

        #expect(results.filter(\.self).count == 1)
        #expect(await trips.calls == [.fetchTrip(detail.id), .leaveTrip(detail.id)])
    }

    @Test(arguments: [TripError.unavailable, .notFound, .plannerCannotLeave])
    func leave_실패_알림을띄우고일정에남는다(error: TripError) async {
        let trips = StubTripRepository(
            fetchTripResult: .failure(.notFound),
            leaveTripResult: .failure(error)
        )
        let viewModel = await makeJoinedViewModel(trips: trips)
        let joinedState = viewModel.state

        let didLeave = await viewModel.leave()

        #expect(!didLeave)
        #expect(viewModel.leaveFailure == error)
        #expect(viewModel.state == joinedState)
        #expect(!viewModel.isLeaving)
    }

    @Test
    func leave_실패뒤다시시도_성공하면나간다() async {
        let trips = StubTripRepository(
            fetchTripResult: .failure(.notFound),
            leaveTripResult: .failure(.unavailable)
        )
        let viewModel = await makeJoinedViewModel(trips: trips)
        _ = await viewModel.leave()
        await trips.setLeaveTripResult(.success(()))

        let didLeave = await viewModel.leave()

        #expect(didLeave)
        #expect(await trips.calls == [.fetchTrip(detail.id), .leaveTrip(detail.id), .leaveTrip(detail.id)])
    }

    @Test
    func leave_일정화면이아니면_요청하지않는다() async {
        let trips = StubTripRepository(fetchTripResult: .failure(.notFound))
        let viewModel = makeViewModel(StubInvitationRepository(), trips: trips)
        await viewModel.load()

        let didLeave = await viewModel.leave()

        #expect(!didLeave)
        #expect(await trips.calls == [.fetchTrip(detail.id)])
    }

    private func makeJoinedViewModel(trips: StubTripRepository) async -> TripInvitationViewModel {
        let viewModel = makeViewModel(StubInvitationRepository(joinResult: .success(detail)), trips: trips)
        await viewModel.load()
        _ = await viewModel.join()
        return viewModel
    }

    private func makeViewModel(
        _ repository: StubInvitationRepository,
        trips: StubTripRepository
    ) -> TripInvitationViewModel {
        TripInvitationViewModel(
            code: code,
            invitationRepository: repository,
            tripRepository: trips,
            scheduleRepository: StubScheduleRepository(),
            calendar: TripCalendar.seoul
        )
    }
}
