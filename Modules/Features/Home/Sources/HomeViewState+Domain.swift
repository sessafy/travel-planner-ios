//
//  HomeViewState+Domain.swift
//  Home
//

import Domain
import Foundation

extension HomeViewState {
    /// 내 여행 목록으로 홈 표시 값을 만든다.
    ///
    /// 서버가 준 순서를 지킨 채 한 목록("내 여행")으로 담는다. 태그는 끝난 여행이면 "끝난 여행",
    /// 아니면 의견 받는 중·확정 단계를 따른다.
    init(nickname: String?, trips: [TripSummary]) {
        self.init(
            nickname: nickname,
            trips: trips.map { trip in
                HomeTrip(id: trip.id, title: trip.title, summary: Self.summary(of: trip), status: Self.status(of: trip))
            }
        )
    }

    static func status(of trip: TripSummary) -> HomeTrip.Status {
        if trip.isEnded {
            return .ended
        }
        switch trip.phase {
        case .collecting: return .collecting
        case .confirmed: return .confirmed
        }
    }

    /// "강원 강릉 · 12.27 - 12.29".
    /// 당일치기(시작일과 종료일이 같다)는 날짜를 한 번만 쓴다: "강원 속초 · 11.15".
    static func summary(of trip: TripSummary) -> String {
        let start = monthDay(trip.startDate)
        guard trip.startDate != trip.endDate else {
            return String(localized: "\(trip.region.fullName) · \(start)", bundle: .module)
        }
        let end = monthDay(trip.endDate)
        return String(localized: "\(trip.region.fullName) · \(start) - \(end)", bundle: .module)
    }

    /// "12.27". 연·월·일 숫자를 그대로 쓰므로 타임존과 무관하다.
    private static func monthDay(_ date: LocalDate) -> String {
        String(format: DateFormat.monthDay, date.month, date.day)
    }
}

private enum DateFormat {
    static let monthDay = "%02d.%02d"
}
