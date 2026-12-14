//
//  TripInvitationViewState+Domain.swift
//  Trip
//

import Domain
import Foundation

extension TripInvitationViewState {
    /// 서버의 초대 미리보기로 표시 값을 만든다.
    init(preview: InvitationPreview, calendar: Calendar) {
        self.init(
            tripID: preview.tripID,
            inviterNickname: preview.plannerNickname,
            title: preview.title,
            region: preview.region.fullName,
            dateRangeWithWeekday: TripDateText.rangeWithWeekday(
                from: preview.startDate,
                to: preview.endDate,
                calendar: calendar
            ),
            candidateCount: preview.candidateCount,
            memberCount: preview.memberCount,
            capacity: preview.maxMemberCount
        )
    }
}
