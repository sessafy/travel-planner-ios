//
//  TripInviteViewState+Sample.swift
//  Trip
//

import Domain
import Foundation
import TripInterface

/// 시안(노드 86:1531)과 같은 값. 데모·프리뷰와 서버 연동 전 화면 확인에 쓴다.
public extension TripInviteViewState {
    /// 서버 연동 전 초대 화면이 보여 줄 샘플.
    ///
    /// 여행 요약과 인원은 같은 식별자의 상세 샘플(`TripDetailViewState.sample(for:)`)에서 만든다.
    /// 상세의 반응 현황과 초대 화면의 인원이 어긋나지 않게 하기 위해서다.
    static func sample(for id: TripID) -> TripInviteViewState {
        sample(for: id, detail: TripDetailViewState.sample(for: id))
    }

    /// 막 만든 여행의 초대 화면 샘플. 식별자는 서버가 준 값을 쓰고, 인원은 나 혼자인 샘플에서 가져온다.
    ///
    /// 만들기가 서버와 이어져 식별자가 샘플 식별자와 다르므로 `sample(for:)` 로는 혼자인 샘플을 고를 수 없다.
    /// 초대 화면이 서버와 이어지면 지운다.
    static func newlyCreatedSample(for id: TripID) -> TripInviteViewState {
        sample(for: id, detail: TripDetailViewState.sample(for: TripDetailViewState.soloSampleID))
    }

    /// 시안(여행 만들기 2/2)처럼 막 만든 여행. 나 혼자다.
    static let sample = sample(for: TripDetailViewState.soloSampleID)

    private static func sample(for id: TripID, detail: TripDetailViewState) -> TripInviteViewState {
        TripInviteViewState(
            id: id,
            tripSummary: String(localized: "\(detail.title) · \(detail.region) · \(detail.dateRange)", bundle: .module),
            memberSummary: memberSummary(memberCount: detail.members.count, capacity: detail.capacity),
            inviteCode: SampleValue.inviteCode,
            inviteLink: SampleValue.inviteLink
        )
    }
}

/// 샘플 문구 규칙. 테스트에서 부르려고 모듈 안에만 연다(위 `public extension` 에 두면 public 이 된다).
extension TripInviteViewState {
    /// "3/4명 · 1자리 남음". 자리가 없으면 남은 자리를 붙이지 않는다.
    static func memberSummary(memberCount: Int, capacity: Int) -> String {
        let count = String(localized: "\(memberCount)/\(capacity)명", bundle: .module)
        let remaining = capacity - memberCount
        guard remaining > 0 else { return count }
        return String(localized: "\(count) · \(remaining)자리 남음", bundle: .module)
    }
}

private enum SampleValue {
    static let inviteCode = "K7Q2MX"
    /// 초대 링크 형식은 아직 정해지지 않았다. 복사 동작을 확인하기 위한 자리표시 값이다.
    static let inviteLink = "https://travelplanner.example/invite/K7Q2MX"
}
