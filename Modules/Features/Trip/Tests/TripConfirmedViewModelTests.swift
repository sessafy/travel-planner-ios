//
//  TripConfirmedViewModelTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

/// 확정 완료 화면(결정 S9).
@MainActor
@Suite("TripConfirmedViewModel")
struct TripConfirmedViewModelTests {
    private let tripID = TripID(TripFixtureValue.trip)

    @Test
    func load_성공_요약에일정장소수() async throws {
        let viewModel = makeViewModel(StubTripRepository(), StubScheduleRepository())

        await viewModel.load()

        let trip = try #require(viewModel.trip)
        #expect(viewModel.state == .loaded)
        #expect(TripConfirmedSummary.tripText(for: trip) == "강원 강릉 · 12.27 - 12.29 · 장소 2곳")
    }

    @Test
    func load_성공_서버초대코드로링크() async throws {
        let viewModel = makeViewModel(StubTripRepository(), StubScheduleRepository())

        await viewModel.load()

        let invite = try #require(viewModel.invite)
        #expect(invite.inviteCode == "K7Q2MX")
        #expect(invite.inviteLink.contains("K7Q2MX"))
    }

    @Test
    func load_일정읽기실패_failed() async {
        let schedules = StubScheduleRepository(fetchScheduleResult: .failure(.unavailable))
        let viewModel = makeViewModel(StubTripRepository(), schedules)

        await viewModel.load()

        #expect(viewModel.state == .failed(.unavailable))
        #expect(viewModel.trip == nil)
        #expect(viewModel.canRetry)
    }

    @Test
    func load_여행읽기실패_failed() async {
        let viewModel = makeViewModel(
            StubTripRepository(fetchTripResult: .failure(.notFound)),
            StubScheduleRepository()
        )

        await viewModel.load()

        #expect(viewModel.state == .failed(.notFound))
        #expect(!viewModel.canRetry)
    }

    @Test
    func canRetry_읽기성공_false() async {
        let viewModel = makeViewModel(StubTripRepository(), StubScheduleRepository())

        await viewModel.load()

        #expect(viewModel.state == .loaded)
        #expect(!viewModel.canRetry)
    }

    private func makeViewModel(_ trips: StubTripRepository, _ schedules: StubScheduleRepository) -> TripConfirmedViewModel {
        TripConfirmedViewModel(
            tripID: tripID,
            tripRepository: trips,
            scheduleRepository: schedules,
            inviteLinkScheme: "travelplanner",
            calendar: TripCalendar.seoul
        )
    }
}
