//
//  TripInviteViewState.swift
//  Trip
//

import Domain
import TripInterface

/// 동행자 초대 화면이 그리는 값. 문자열은 이미 사람이 읽는 형태다.
public struct TripInviteViewState: Hashable, Sendable {
    public init(
        id: TripID,
        tripSummary: String,
        memberSummary: String,
        inviteCode: String,
        inviteLink: String
    ) {
        self.id = id
        self.tripSummary = tripSummary
        self.memberSummary = memberSummary
        self.inviteCode = inviteCode
        self.inviteLink = inviteLink
    }

    public let id: TripID
    /// "강릉 바다 보러 가자 · 강원 강릉 · 12.27 - 12.29".
    public let tripSummary: String
    /// "1/4명 · 3자리 남음".
    public let memberSummary: String
    /// "K7Q2MX". 링크와 같은 여행으로 들어간다.
    public let inviteCode: String
    /// 복사할 초대 링크.
    public let inviteLink: String
}
