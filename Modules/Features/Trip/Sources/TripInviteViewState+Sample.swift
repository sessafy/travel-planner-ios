//
//  TripInviteViewState+Sample.swift
//  Trip
//

import Domain
import Foundation
import TripInterface

/// 시안(노드 86:1531)과 같은 값. 데모·프리뷰·테스트에만 쓴다.
/// 초대 화면(`TripInviteView`)은 서버 값을 쓴다(`TripInviteViewState+Domain`).
public extension TripInviteViewState {
    /// 확정 완료 화면이 보여 줄 샘플.
    ///
    /// 여행 요약과 인원은 같은 식별자의 상세 샘플(`TripDetailViewState.sample(for:)`)에서 만든다.
    /// 상세의 반응 현황과 초대 화면의 인원이 어긋나지 않게 하기 위해서다.
    static func sample(for id: TripID) -> TripInviteViewState {
        sample(for: id, detail: TripDetailViewState.sample(for: id))
    }

    /// 시안(여행 만들기 2/2)처럼 막 만든 여행. 나 혼자다.
    static let sample = sample(for: TripDetailViewState.soloSampleID)

    private static func sample(for id: TripID, detail: TripDetailViewState) -> TripInviteViewState {
        TripInviteViewState(
            id: id,
            title: detail.title,
            tripSummary: String(localized: "\(detail.title) · \(detail.region) · \(detail.dateRange)", bundle: .module),
            cardSummary: cardSummary(
                region: detail.region,
                dateRange: detail.dateRange,
                memberCount: detail.members.count,
                capacity: detail.capacity
            ),
            memberSummary: memberSummary(memberCount: detail.members.count, capacity: detail.capacity),
            remainingSeats: max(detail.capacity - detail.members.count, 0),
            inviteCode: SampleValue.inviteCode,
            inviteLink: SampleValue.inviteLink
        )
    }
}

private enum SampleValue {
    static let inviteCode = "K7Q2MX"
    /// 앱 스킴의 초대 링크(`TripInviteLink`).
    static let inviteLink = "travelplanner://invite/K7Q2MX"
}
