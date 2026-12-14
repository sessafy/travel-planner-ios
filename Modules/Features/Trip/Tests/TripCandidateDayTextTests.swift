//
//  TripCandidateDayTextTests.swift
//  TripTests
//

import Testing
@testable import Trip

@Suite("후보 DAY 배지 문구")
struct TripCandidateDayTextTests {
    @Test
    func text_일정없음_nil() {
        #expect(TripCandidateDayText.text(for: []) == nil)
    }

    @Test
    func text_하루_DAY한개() {
        #expect(TripCandidateDayText.text(for: [1]) == "DAY 1")
    }

    @Test
    func text_여러날_가운뎃점으로이음() {
        #expect(TripCandidateDayText.text(for: [1, 3]) == "DAY 1·3")
    }
}
