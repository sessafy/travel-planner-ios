//
//  TripInvitationViewState.swift
//  Trip
//

import Domain
import TripInterface

/// 초대 링크로 들어온 동행자가 보는 진입 화면(7.1)의 값. 문자열은 이미 사람이 읽는 형태다.
public struct TripInvitationViewState: Hashable, Sendable {
    public init(
        tripID: TripID,
        inviterNickname: String,
        title: String,
        region: String,
        dateRangeWithWeekday: String,
        candidateCount: Int,
        memberCount: Int,
        capacity: Int
    ) {
        self.tripID = tripID
        self.inviterNickname = inviterNickname
        self.title = title
        self.region = region
        self.dateRangeWithWeekday = dateRangeWithWeekday
        self.candidateCount = candidateCount
        self.memberCount = memberCount
        self.capacity = capacity
    }

    /// 참여한 뒤 후보 반응 화면을 열 때 쓴다.
    public let tripID: TripID
    /// 초대한 사람(계획자) 닉네임.
    public let inviterNickname: String
    public let title: String
    /// "강원 강릉".
    public let region: String
    /// "12.27 (일) - 12.29 (화)".
    public let dateRangeWithWeekday: String
    public let candidateCount: Int
    /// 지금 참여한 인원. 계획자를 포함한다.
    public let memberCount: Int
    /// 최대 인원.
    public let capacity: Int
}
