//
//  TripDetailViewState+Domain.swift
//  Trip
//

import Domain
import Foundation

extension TripDetailViewState {
    /// 서버의 여행 상세로 표시 값을 만든다.
    ///
    /// 후보·일정·멤버별 응답 여부는 아직 서버 값으로 채우지 않는다(계획 D8). 후보·일정은 비우고 응답은 `false` 다.
    init(detail: TripDetail, calendar: Calendar) {
        let duration = TripDateText.duration(from: detail.startDate, to: detail.endDate, calendar: calendar)
        let period = TripDateText.period(from: detail.startDate, to: detail.endDate, calendar: calendar)
        let headcount = String(
            localized: "\(detail.participants.count)/\(detail.maxMemberCount)명",
            bundle: .module
        )
        self.init(
            id: detail.id,
            title: detail.title,
            regionSummary: String(localized: "\(detail.region.fullName) · \(duration)", bundle: .module),
            region: detail.region.fullName,
            dateRange: TripDateText.range(from: detail.startDate, to: detail.endDate),
            status: TripStatus(detail.phase),
            periodSummary: String(localized: "\(period) · \(headcount)", bundle: .module),
            candidates: [],
            scheduleDays: [],
            members: detail.participants.map {
                TripMember(id: String($0.memberID), nickname: $0.nickname, hasResponded: false)
            },
            capacity: detail.maxMemberCount
        )
    }
}

extension TripStatus {
    init(_ phase: TripPhase) {
        switch phase {
        case .collecting:
            self = .collectingOpinions
        case .confirmed:
            self = .confirmed
        }
    }
}
