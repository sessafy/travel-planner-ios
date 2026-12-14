//
//  TripCompanionScheduleViewStateDomainTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

@Suite("TripCompanionScheduleViewState+Domain")
struct TripCompanionScheduleViewStateDomainTests {
    @Test
    func init_계획자닉네임_참여자에서찾는다() {
        let detail = TripDetail.fixture(participants: [
            .fixture(memberID: TripFixtureValue.companion, nickname: "바다좋아", role: .companion),
            .fixture(),
        ])

        let state = TripCompanionScheduleViewState(detail: detail, calendar: TripCalendar.seoul)

        #expect(state.plannerNickname == "여행가는구름")
    }

    @Test
    func init_계획자없음_빈닉네임() {
        let detail = TripDetail.fixture(participants: [
            .fixture(memberID: TripFixtureValue.companion, nickname: "바다좋아", role: .companion),
        ])

        let state = TripCompanionScheduleViewState(detail: detail, calendar: TripCalendar.seoul)

        #expect(state.plannerNickname.isEmpty)
    }

    @Test
    func init_일정_비어있다() {
        let state = TripCompanionScheduleViewState(detail: .fixture(phase: .confirmed), calendar: TripCalendar.seoul)

        #expect(state.trip.scheduleDays.isEmpty)
    }
}
