//
//  TripDateBounds.swift
//  Trip
//

import Domain
import Foundation

/// 여행 기간으로 고를 수 있는 날짜 범위. 서버 검증(`INVALID_TRIP_PERIOD`)과 같은 규칙이다.
///
/// 시작일은 오늘(한국 시간) 이후, 종료일은 시작일부터 98일 뒤(99일 여행)까지다.
/// 피커가 범위 밖 날짜를 고르지 못하게 막아 대부분의 400 을 피한다(계획 D14). 최종 판단은 서버가 한다.
enum TripDateBounds {
    /// 시작일 다음 날부터 셀 때 최대 일 수. 시작일을 포함해 99일이다.
    static let maximumNights = 98

    /// 시작일로 고를 수 있는 날짜. 오늘부터다.
    static func startRange(today: LocalDate) -> PartialRangeFrom<LocalDate> {
        today...
    }

    /// 종료일로 고를 수 있는 날짜. 시작일부터 시작일+98일까지다.
    static func endRange(start: LocalDate, calendar: Calendar) -> ClosedRange<LocalDate> {
        start ... start.adding(days: maximumNights, in: calendar)
    }

    /// 시작일이 바뀐 뒤에도 종료일이 범위 안에 있도록 맞춘다. 앞이면 시작일로, 너무 뒤면 상한으로 당긴다.
    static func clampedEnd(_ end: LocalDate, start: LocalDate, calendar: Calendar) -> LocalDate {
        let range = endRange(start: start, calendar: calendar)
        return min(max(end, range.lowerBound), range.upperBound)
    }
}
