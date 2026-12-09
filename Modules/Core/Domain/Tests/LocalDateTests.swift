//
//  LocalDateTests.swift
//  DomainTests
//

import Domain
import DomainTesting
import Foundation
import Testing

@Suite("LocalDate")
struct LocalDateTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: TimeZoneID.seoul) ?? .gmt
        return calendar
    }()

    @Test
    func init_2월30일_nil() {
        #expect(LocalDate(year: 2026, month: 2, day: 30) == nil)
    }

    @Test
    func init_13월_nil() {
        #expect(LocalDate(year: 2026, month: 13, day: 1) == nil)
    }

    @Test
    func init_윤년2월29일_값() {
        #expect(LocalDate(year: 2028, month: 2, day: 29) != nil)
    }

    @Test
    func init_평년2월29일_nil() {
        #expect(LocalDate(year: 2100, month: 2, day: 29) == nil)
    }

    @Test
    func addingDays_월말_다음달() {
        #expect(LocalDate.fixture(2026, 4, 30).adding(days: 1, in: calendar) == .fixture(2026, 5, 1))
    }

    @Test
    func addingDays_연말_다음해() {
        #expect(LocalDate.fixture(2026, 12, 30).adding(days: 3, in: calendar) == .fixture(2027, 1, 2))
    }

    @Test
    func addingDays_윤년2월28일_2월29일() {
        #expect(LocalDate.fixture(2028, 2, 28).adding(days: 1, in: calendar) == .fixture(2028, 2, 29))
    }

    @Test
    func addingDays_음수_앞날짜() {
        #expect(LocalDate.fixture(2027, 3, 1).adding(days: -1, in: calendar) == .fixture(2027, 2, 28))
    }

    @Test
    func daysTo_연을넘는기간_일수() {
        #expect(LocalDate.fixture(2026, 12, 27).days(to: .fixture(2027, 1, 3), in: calendar) == 7)
    }

    @Test
    func daysTo_앞날짜_음수() {
        #expect(LocalDate.fixture(2026, 12, 29).days(to: .fixture(2026, 12, 27), in: calendar) == -2)
    }

    @Test
    func initDate_서울캘린더UTC15시_다음날() throws {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        let date = try #require(utc.date(from: DateComponents(year: 2026, month: 12, day: 23, hour: 15)))

        #expect(LocalDate(date: date, in: calendar) == .fixture(2026, 12, 24))
    }

    @Test
    func dateIn_서울캘린더_그날자정() {
        let date = LocalDate.fixture(2026, 12, 24).date(in: calendar)

        #expect(calendar.dateComponents([.year, .month, .day, .hour], from: date)
            == DateComponents(year: 2026, month: 12, day: 24, hour: 0))
    }

    @Test
    func comparable_연월일순() {
        #expect(LocalDate.fixture(2026, 12, 31) < .fixture(2027, 1, 1))
    }
}

private enum TimeZoneID {
    static let seoul = "Asia/Seoul"
}
