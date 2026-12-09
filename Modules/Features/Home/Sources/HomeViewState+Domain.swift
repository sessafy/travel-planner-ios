//
//  HomeViewState+Domain.swift
//  Home
//

import Domain
import Foundation

extension HomeViewState {
    /// 내 여행 목록으로 홈 표시 값을 만든다.
    ///
    /// 서버가 준 순서를 지킨 채 의견 받는 중인 여행은 "계획 중인 여행" 카드로, 확정된 여행은 "확정된 여행" 행으로 나눈다.
    /// 끝난 여행은 같은 자리에 "끝남" 태그를 단다.
    init(nickname: String?, trips: [TripSummary]) {
        var planned: [HomePlannedTrip] = []
        var confirmed: [HomeConfirmedTrip] = []
        for trip in trips {
            let summary = Self.summary(of: trip)
            switch trip.phase {
            case .collecting:
                planned.append(
                    HomePlannedTrip(id: trip.id, title: trip.title, summary: summary, isEnded: trip.isEnded)
                )
            case .confirmed:
                confirmed.append(
                    HomeConfirmedTrip(id: trip.id, title: trip.title, summary: summary, isEnded: trip.isEnded)
                )
            }
        }
        self.init(nickname: nickname, plannedTrips: planned, confirmedTrips: confirmed)
    }

    /// "강원 강릉 · 12.27 - 12.29".
    static func summary(of trip: TripSummary) -> String {
        let start = monthDay(trip.startDate)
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
