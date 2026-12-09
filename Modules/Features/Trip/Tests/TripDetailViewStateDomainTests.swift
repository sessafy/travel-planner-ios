//
//  TripDetailViewStateDomainTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

@Suite("TripDetailViewState+Domain")
struct TripDetailViewStateDomainTests {
    private let state = TripDetailViewState(detail: .fixture(), calendar: TripCalendar.seoul)

    @Test
    func init_헤더문구_지역과기간과인원() {
        #expect(state.regionSummary == "강원 강릉 · 2박 3일")
        #expect(state.periodSummary == "2026.12.27 (일) - 12.29 (화) · 2/4명")
    }

    @Test
    func init_후보와일정은비고응답은false() {
        #expect(state.candidates.isEmpty)
        #expect(state.scheduleDays.isEmpty)
        #expect(state.members.allSatisfy { !$0.hasResponded })
    }

    @Test
    func init_참여자_멤버로옮긴다() {
        #expect(state.members.map(\.nickname) == ["여행가는구름", "바다좋아"])
    }

    @Test
    func init_확정_확정상태() {
        let confirmed = TripDetailViewState(detail: .fixture(phase: .confirmed), calendar: TripCalendar.seoul)

        #expect(confirmed.status == .confirmed)
    }
}
