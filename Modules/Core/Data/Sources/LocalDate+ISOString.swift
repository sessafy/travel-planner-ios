//
//  LocalDate+ISOString.swift
//  Data
//

import Domain

/// 서버 명세의 `format: date`(`"yyyy-MM-dd"`) 문자열과 `LocalDate` 를 오간다.
///
/// 날짜 포맷터를 쓰지 않는다. 포맷터는 타임존을 거쳐 `Date` 로 바꾸므로 기기 타임존에 따라 하루가 밀릴 수 있다.
/// 숫자 세 조각을 직접 읽고 `LocalDate.init?` 로 달력에 있는 날짜인지 확인한다.
extension LocalDate {
    /// 형식이 틀리거나 달력에 없는 날짜면 `nil` 이다.
    init?(isoString: String) {
        let parts = isoString.split(separator: ISODate.separator, omittingEmptySubsequences: false)
        guard parts.count == ISODate.partCount,
              let yearPart = parts.first, let monthPart = parts.dropFirst().first, let dayPart = parts.last,
              yearPart.count == ISODate.yearLength,
              monthPart.count == ISODate.monthDayLength,
              dayPart.count == ISODate.monthDayLength,
              parts.allSatisfy({ $0.allSatisfy { $0.isASCII && $0.isNumber } }),
              let year = Int(yearPart), let month = Int(monthPart), let day = Int(dayPart)
        else { return nil }
        self.init(year: year, month: month, day: day)
    }

    /// `"2026-12-24"` 형식.
    var isoString: String {
        [
            Self.padded(year, to: ISODate.yearLength),
            Self.padded(month, to: ISODate.monthDayLength),
            Self.padded(day, to: ISODate.monthDayLength),
        ].joined(separator: String(ISODate.separator))
    }

    private static func padded(_ value: Int, to length: Int) -> String {
        let digits = String(value)
        return String(repeating: ISODate.padding, count: max(0, length - digits.count)) + digits
    }
}

private enum ISODate {
    static let separator: Character = "-"
    static let padding = "0"
    static let partCount = 3
    static let yearLength = 4
    static let monthDayLength = 2
}
