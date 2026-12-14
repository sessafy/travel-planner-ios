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

        let state = TripCompanionScheduleViewState(detail: detail, schedule: nil, calendar: TripCalendar.seoul)

        #expect(state.plannerNickname == "여행가는구름")
    }

    @Test
    func init_계획자없음_빈닉네임() {
        let detail = TripDetail.fixture(participants: [
            .fixture(memberID: TripFixtureValue.companion, nickname: "바다좋아", role: .companion),
        ])

        let state = TripCompanionScheduleViewState(detail: detail, schedule: nil, calendar: TripCalendar.seoul)

        #expect(state.plannerNickname.isEmpty)
    }

    @Test
    func init_일정없음_비어있다() {
        let state = TripCompanionScheduleViewState(
            detail: .fixture(phase: .confirmed),
            schedule: nil,
            calendar: TripCalendar.seoul
        )

        #expect(state.trip.scheduleDays.isEmpty)
    }

    @Test
    func init_일정있음_날짜별장소를옮긴다() {
        let state = TripCompanionScheduleViewState(
            detail: .fixture(phase: .confirmed),
            schedule: .fixture(),
            calendar: TripCalendar.seoul
        )

        #expect(state.trip.scheduleDays.map(\.places.count) == [2, 0, 0])
    }
}
