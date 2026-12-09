//
//  TripDateTextTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

@Suite("TripDateText")
struct TripDateTextTests {
    private let calendar = TripCalendar.seoul

    @Test
    func monthDayWeekday_2026년12월27일_일요일() {
        #expect(TripDateText.monthDayWeekday(.fixture(2026, 12, 27), calendar: calendar) == "12.27 (일)")
    }

    @Test
    func duration_2박3일() {
        #expect(TripDateText.duration(from: .fixture(2026, 12, 27), to: .fixture(2026, 12, 29), calendar: calendar)
            == "2박 3일")
    }

    @Test
    func duration_같은날_당일() {
        #expect(TripDateText.duration(from: .fixture(2026, 12, 27), to: .fixture(2026, 12, 27), calendar: calendar)
            == "당일")
    }

    @Test
    func period_시작은연도포함_끝은연도없음() {
        #expect(TripDateText.period(from: .fixture(2026, 12, 27), to: .fixture(2026, 12, 29), calendar: calendar)
            == "2026.12.27 (일) - 12.29 (화)")
    }

    @Test
    func range_점과하이픈() {
        #expect(TripDateText.range(from: .fixture(2026, 12, 27), to: .fixture(2027, 1, 2)) == "12.27 - 01.02")
    }
}
