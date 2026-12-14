//
//  TripCompanionScheduleViewState+Domain.swift
//  Trip
//

import Domain
import Foundation

extension TripCompanionScheduleViewState {
    /// 서버의 여행 상세와 일정으로 표시 값을 만든다. 후보는 그리지 않아 읽지 않는다.
    /// 일정이 `nil` 이면(읽지 못함) 빈 일정으로 보인다.
    ///
    /// 계획자가 참여자 목록에 없으면(서버 계약 위반) 닉네임을 비운다. 헤더의 나머지는 그대로 보인다.
    init(detail: TripDetail, schedule: TripSchedule?, calendar: Calendar) {
        let planner = detail.participants.first { $0.role == .planner }
        self.init(
            trip: TripDetailViewState(
                detail: detail,
                candidates: [],
                status: nil,
                schedule: schedule,
                calendar: calendar
            ),
            plannerNickname: planner?.nickname ?? ""
        )
    }
}
