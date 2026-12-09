//
//  TripDateBoundsTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

@Suite("TripDateBounds")
struct TripDateBoundsTests {
    private let calendar = TripCalendar.seoul
    private let start = LocalDate.fixture(2026, 12, 27)

    @Test
    func startRange_하한이오늘() {
        let today = LocalDate.fixture(2026, 12, 9)

        #expect(TripDateBounds.startRange(today: today).lowerBound == today)
    }

    @Test
    func endRange_상한이시작일더하기98일() {
        #expect(TripDateBounds.endRange(start: start, calendar: calendar).upperBound == .fixture(2027, 4, 4))
    }

    @Test
    func clampedEnd_상한넘음_상한으로() {
        let end = TripDateBounds.clampedEnd(.fixture(2027, 6, 1), start: start, calendar: calendar)

        #expect(end == .fixture(2027, 4, 4))
    }

    @Test
    func clampedEnd_시작일앞_시작일로() {
        #expect(TripDateBounds.clampedEnd(.fixture(2026, 12, 1), start: start, calendar: calendar) == start)
    }
}
