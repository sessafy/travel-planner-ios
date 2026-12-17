//
//  TripShareMessage.swift
//  Trip
//

/// 카카오톡으로 보낼 메시지. 문구는 이미 사람이 읽는 형태다.
///
/// 받은 사람이 버튼을 누르면 `link`(초대 링크)로 앱이 열린다. 링크를 메시지에 어떻게 싣는지는 App 의 어댑터가 정한다.
public struct TripShareMessage: Hashable, Sendable {
    public init(text: String, buttonTitle: String, link: String) {
        self.text = text
        self.buttonTitle = buttonTitle
        self.link = link
    }

    /// "'강릉 바다 보러 가자' 여행에 같이 가요!\n강원 강릉 · 12.27 - 12.29 · 멤버 3/4명".
    public let text: String
    /// "여행 참여하기".
    public let buttonTitle: String
    /// "travelplanner://invite/K7Q2MX".
    public let link: String
}

extension TripShareMessage {
    /// 친구 초대(초대 화면 08_2.4, 친구 초대 팝업 33_7.6).
    static func invitation(_ invite: TripInviteViewState) -> TripShareMessage {
        TripShareMessage(
            text: String(localized: "'\(invite.title)' 여행에 같이 가요!\n\(invite.cardSummary)", bundle: .module),
            buttonTitle: String(localized: "여행 참여하기", bundle: .module),
            link: invite.inviteLink
        )
    }

    /// 확정된 일정 공유(확정 완료 화면, 일정 공유 팝업 5.8). 받은 사람은 같은 초대 링크로 참여해 일정을 본다.
    static func confirmedSchedule(trip: TripDetailViewState, invite: TripInviteViewState) -> TripShareMessage {
        TripShareMessage(
            text: String(
                localized: "'\(trip.title)' 여행 일정이 확정됐어요\n\(TripConfirmedSummary.tripText(for: trip))",
                bundle: .module
            ),
            buttonTitle: String(localized: "확정 일정 보기", bundle: .module),
            link: invite.inviteLink
        )
    }
}
