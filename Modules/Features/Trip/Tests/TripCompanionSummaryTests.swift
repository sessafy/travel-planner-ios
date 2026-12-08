//
//  TripCompanionSummaryTests.swift
//  TripTests
//

import Testing
@testable import Trip

@Suite("동행자 확정 일정 헤더 문구")
struct TripCompanionSummaryTests {
    @Test
    func headerText_계획자와인원() {
        let text = TripCompanionSummary.headerText(plannerNickname: "여행가는구름", memberCount: 3, capacity: 4)
        #expect(text == "계획자 여행가는구름 · 3/4명")
    }
}
