//
//  TripConfirmEligibility.swift
//  Trip
//

import TripInterface

/// "일정 확정하기"가 띄울 시트를 고른다. 동행자가 2명 이상이어야 확정할 수 있다.
enum TripConfirmEligibility {
    static let minimumMembers = 2

    static func route(for state: TripDetailViewState) -> TripRoute {
        state.members.count < minimumMembers
            ? .confirmUnavailable(id: state.id)
            : .confirmSchedule(
                id: state.id,
                dayCount: state.scheduleDays.count,
                hasUnresponded: state.members.contains { !$0.hasResponded }
            )
    }
}
