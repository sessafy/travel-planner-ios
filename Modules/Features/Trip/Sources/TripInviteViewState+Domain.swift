//
//  TripInviteViewState+Domain.swift
//  Trip
//

import Domain

extension TripInviteViewState {
    /// 서버의 여행 상세로 초대 화면 값을 만든다.
    ///
    /// - Parameter scheme: 초대 링크의 커스텀 스킴. App 이 주입한다(`TripInviteLink`).
    init(detail: TripDetail, scheme: String) {
        let range = TripDateText.range(from: detail.startDate, to: detail.endDate)
        self.init(
            id: detail.id,
            tripSummary: String(localized: "\(detail.title) · \(detail.region.fullName) · \(range)", bundle: .module),
            memberSummary: Self.memberSummary(memberCount: detail.participants.count, capacity: detail.maxMemberCount),
            inviteCode: detail.inviteCode,
            inviteLink: TripInviteLink.make(code: detail.inviteCode, scheme: scheme)
        )
    }

    /// "3/4명 · 1자리 남음". 자리가 없으면 남은 자리를 붙이지 않는다. 샘플(`+Sample`)도 같은 규칙을 쓴다.
    static func memberSummary(memberCount: Int, capacity: Int) -> String {
        let count = String(localized: "\(memberCount)/\(capacity)명", bundle: .module)
        let remaining = capacity - memberCount
        guard remaining > 0 else { return count }
        return String(localized: "\(count) · \(remaining)자리 남음", bundle: .module)
    }
}
