//
//  TripCompanionScheduleViewState+Sample.swift
//  Trip
//

import Foundation

/// 시안(노드 86:2157)과 같은 값. 데모·프리뷰와 서버 연동 전 화면 확인에 쓴다.
public extension TripCompanionScheduleViewState {
    static let sample = TripCompanionScheduleViewState(
        trip: .confirmedSample,
        plannerNickname: samplePlannerNickname
    )
}

extension TripCompanionScheduleViewState {
    /// 샘플 여행의 계획자. 초대 진입 샘플의 초대자와 같은 사람이다.
    static let samplePlannerNickname = String(localized: "여행가는구름", bundle: .module)
}
