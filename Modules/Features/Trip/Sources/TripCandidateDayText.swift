//
//  TripCandidateDayText.swift
//  Trip
//

import Foundation

/// 후보 행의 "DAY n" 배지 문구. 여러 날이면 "DAY 1·3" 처럼 잇는다.
enum TripCandidateDayText {
    /// 일정에 없으면 `nil`(배지를 그리지 않는다).
    static func text(for scheduledDays: [Int]) -> String? {
        guard !scheduledDays.isEmpty else { return nil }
        let days = scheduledDays.map(String.init).joined(separator: Separator.days)
        return String(localized: "DAY \(days)", bundle: .module)
    }

    private enum Separator {
        static let days = "·"
    }
}
