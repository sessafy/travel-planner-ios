//
//  TripInvitationViewState+Sample.swift
//  Trip
//

import Foundation

/// 시안(노드 86:2089)과 같은 값. 데모·프리뷰와 서버 연동 전 화면 확인에 쓴다.
public extension TripInvitationViewState {
    /// 의견 받는 중인 상세 샘플(`TripDetailViewState.sample`)과 같은 여행이다.
    static let sample: TripInvitationViewState = {
        let detail = TripDetailViewState.sample
        return TripInvitationViewState(
            tripID: detail.id,
            inviterNickname: TripCompanionScheduleViewState.samplePlannerNickname,
            title: detail.title,
            region: detail.region,
            dateRangeWithWeekday: String(localized: "12.27 (일) - 12.29 (화)", bundle: .module),
            candidateCount: detail.candidates.count,
            memberCount: detail.members.count,
            capacity: detail.capacity
        )
    }()
}
