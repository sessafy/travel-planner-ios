//
//  MemberPlaceReaction.swift
//  Domain
//

/// 멤버 한 명이 후보 하나에 남긴 반응.
public struct MemberPlaceReaction: Equatable, Sendable {
    /// 여행 멤버 목록(`TripParticipant.memberID`)과 맞춰 프로필을 찾는다.
    public let memberID: Int64
    public let reaction: PlaceReaction

    public init(memberID: Int64, reaction: PlaceReaction) {
        self.memberID = memberID
        self.reaction = reaction
    }
}
