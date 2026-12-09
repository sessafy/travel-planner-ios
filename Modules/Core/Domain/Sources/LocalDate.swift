//
//  LocalDate.swift
//  Domain
//

import Foundation

/// 시각·타임존이 없는 달력 날짜(연·월·일). 여행 기간처럼 "그날"을 뜻하는 값에 쓴다.
///
/// `Date` 는 시각이라 타임존에 따라 다른 날로 보인다(`"2026-12-24"` 를 GMT 자정으로 읽으면
/// UTC 보다 서쪽 기기에서 23일이 된다). 그래서 날짜끼리의 계산과 `Date` 변환에는
/// 항상 호출 측이 고른 `Calendar` 를 넘긴다. 기본 캘린더는 두지 않는다.
/// 넘기는 캘린더는 그레고리력이어야 한다(연·월·일을 그레고리력 값으로 읽는다).
public struct LocalDate: Hashable, Comparable, Sendable {
    public let year: Int
    public let month: Int
    public let day: Int

    /// 그레고리력에 없는 날짜(2월 30일 등)면 `nil` 이다.
    public init?(year: Int, month: Int, day: Int) {
        guard (Bound.firstMonth ... Bound.lastMonth).contains(month),
              (Bound.firstDay ... Self.daysInMonth(year: year, month: month)).contains(day)
        else { return nil }
        self.year = year
        self.month = month
        self.day = day
    }

    /// `date` 가 `calendar` 의 타임존에서 속한 날짜.
    public init(date: Date, in calendar: Calendar) {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        // 그레고리력 캘린더는 연·월·일을 항상 채운다. 비면 호출 측이 잘못된 캘린더를 넘긴 것이다.
        guard let year = components.year, let month = components.month, let day = components.day else {
            preconditionFailure("캘린더가 연·월·일을 주지 않았다: \(calendar.identifier)")
        }
        self.year = year
        self.month = month
        self.day = day
    }

    /// `calendar` 의 타임존에서 이 날짜가 시작하는 시각.
    public func date(in calendar: Calendar) -> Date {
        let components = DateComponents(year: year, month: month, day: day)
        // 유효성을 init 에서 확인했으므로 그레고리력 캘린더는 항상 시각을 돌려준다.
        guard let date = calendar.date(from: components) else {
            preconditionFailure("유효한 날짜를 시각으로 바꾸지 못했다: \(self)")
        }
        return date
    }

    /// `days` 일 뒤(음수면 앞)의 날짜.
    public func adding(days: Int, in calendar: Calendar) -> LocalDate {
        // 날짜 단위 덧셈은 그레고리력 캘린더에서 실패하지 않는다.
        guard let shifted = calendar.date(byAdding: .day, value: days, to: date(in: calendar)) else {
            preconditionFailure("날짜에 \(days)일을 더하지 못했다: \(self)")
        }
        return LocalDate(date: shifted, in: calendar)
    }

    /// 이 날짜에서 `other` 까지의 일 수. `other` 가 앞이면 음수다.
    public func days(to other: LocalDate, in calendar: Calendar) -> Int {
        let components = calendar.dateComponents([.day], from: date(in: calendar), to: other.date(in: calendar))
        // `.day` 만 요청했으므로 항상 채워진다.
        guard let days = components.day else {
            preconditionFailure("날짜 차이를 계산하지 못했다: \(self) → \(other)")
        }
        return days
    }

    public static func < (lhs: LocalDate, rhs: LocalDate) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    private static func daysInMonth(year: Int, month: Int) -> Int {
        switch month {
        case Month.february:
            isLeapYear(year) ? Bound.leapFebruaryDays : Bound.februaryDays
        case Month.april, Month.june, Month.september, Month.november:
            Bound.shortMonthDays
        default:
            Bound.longMonthDays
        }
    }

    private static func isLeapYear(_ year: Int) -> Bool {
        (year.isMultiple(of: LeapRule.every) && !year.isMultiple(of: LeapRule.exceptCentury))
            || year.isMultiple(of: LeapRule.butEvery)
    }
}

private enum Bound {
    static let firstMonth = 1
    static let lastMonth = 12
    static let firstDay = 1
    static let februaryDays = 28
    static let leapFebruaryDays = 29
    static let shortMonthDays = 30
    static let longMonthDays = 31
}

private enum Month {
    static let february = 2
    static let april = 4
    static let june = 6
    static let september = 9
    static let november = 11
}

private enum LeapRule {
    static let every = 4
    static let exceptCentury = 100
    static let butEvery = 400
}
