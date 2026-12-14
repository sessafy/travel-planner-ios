//
//  TripDateText.swift
//  Trip
//

import Domain
import Foundation

/// 여행 날짜를 화면 문구로 조립한다. 연·월·일 숫자를 그대로 쓰고 요일만 캘린더로 계산한다.
///
/// 형식은 시안 문구에 맞춘다: `"12.27"`, `"12.27 (일)"`, `"2026.12.27 (일)"`, `"2박 3일"`.
enum TripDateText {
    /// "12.27".
    static func monthDay(_ date: LocalDate) -> String {
        String(format: Format.monthDay, date.month, date.day)
    }

    /// "12.27 - 12.29".
    static func range(from start: LocalDate, to end: LocalDate) -> String {
        String(localized: "\(monthDay(start)) - \(monthDay(end))", bundle: .module)
    }

    /// "12.27 (일)".
    static func monthDayWeekday(_ date: LocalDate, calendar: Calendar) -> String {
        String(localized: "\(monthDay(date)) (\(weekday(date, calendar: calendar)))", bundle: .module)
    }

    /// "12.27 (일) - 12.29 (화)".
    static func rangeWithWeekday(from start: LocalDate, to end: LocalDate, calendar: Calendar) -> String {
        let startText = monthDayWeekday(start, calendar: calendar)
        let endText = monthDayWeekday(end, calendar: calendar)
        return String(localized: "\(startText) - \(endText)", bundle: .module)
    }

    /// "2026.12.27 (일)".
    static func fullDate(_ date: LocalDate, calendar: Calendar) -> String {
        let yearMonthDay = String(format: Format.yearMonthDay, date.year, date.month, date.day)
        return String(localized: "\(yearMonthDay) (\(weekday(date, calendar: calendar)))", bundle: .module)
    }

    /// "2026.12.27 (일) - 12.29 (화)". 끝 날짜는 연도를 뺀다.
    static func period(from start: LocalDate, to end: LocalDate, calendar: Calendar) -> String {
        let startText = fullDate(start, calendar: calendar)
        let endText = monthDayWeekday(end, calendar: calendar)
        return String(localized: "\(startText) - \(endText)", bundle: .module)
    }

    /// "2박 3일". 하루짜리는 "당일".
    static func duration(from start: LocalDate, to end: LocalDate, calendar: Calendar) -> String {
        let nights = start.days(to: end, in: calendar)
        guard nights > 0 else {
            return String(localized: "당일", bundle: .module)
        }
        return String(localized: "\(nights)박 \(nights + 1)일", bundle: .module)
    }

    /// "일" ~ "토". `Calendar.component(.weekday)` 는 일요일이 1 이다.
    private static func weekday(_ date: LocalDate, calendar: Calendar) -> String {
        let index = calendar.component(.weekday, from: date.date(in: calendar)) - 1
        let names = weekdayNames
        return names.indices.contains(index) ? names[index] : ""
    }

    private static var weekdayNames: [String] {
        [
            String(localized: "일", bundle: .module),
            String(localized: "월", bundle: .module),
            String(localized: "화", bundle: .module),
            String(localized: "수", bundle: .module),
            String(localized: "목", bundle: .module),
            String(localized: "금", bundle: .module),
            String(localized: "토", bundle: .module),
        ]
    }
}

private enum Format {
    static let monthDay = "%02d.%02d"
    static let yearMonthDay = "%04d.%02d.%02d"
}
