//
//  TripInviteViewState.swift
//  Trip
//

import Domain
import TripInterface

/// 동행자 초대 화면(08_2.4)과 친구 초대 팝업(33_7.6)이 그리는 값. 문자열은 이미 사람이 읽는 형태다.
///
/// 초대 코드는 링크를 만드는 데만 쓴다. 서버 명세대로 사용자에게 코드 자체를 보여 주지 않는다.
public struct TripInviteViewState: Hashable, Sendable {
    public init(
        id: TripID,
        title: String,
        tripSummary: String,
        cardSummary: String,
        memberSummary: String,
        remainingSeats: Int,
        inviteCode: String,
        inviteLink: String
    ) {
        self.id = id
        self.title = title
        self.tripSummary = tripSummary
        self.cardSummary = cardSummary
        self.memberSummary = memberSummary
        self.remainingSeats = remainingSeats
        self.inviteCode = inviteCode
        self.inviteLink = inviteLink
    }

    public let id: TripID
    /// "강릉 바다 보러 가자".
    public let title: String
    /// "강릉 바다 보러 가자 · 강원 강릉 · 12.27 - 12.29". 만든 직후 화면의 부제다.
    public let tripSummary: String
    /// "강원 강릉 · 12.27 - 12.29 · 멤버 3/4명". 친구 초대 팝업의 여행 카드에 쓴다.
    public let cardSummary: String
    /// "1/4명 · 3자리 남음".
    public let memberSummary: String
    /// 남은 자리. 정원이 찼으면 0 이다.
    public let remainingSeats: Int
    /// "K7Q2MX". 링크를 만드는 데 쓴다. 화면에 보이지 않는다.
    public let inviteCode: String
    /// 복사·공유할 초대 링크.
    public let inviteLink: String
}
