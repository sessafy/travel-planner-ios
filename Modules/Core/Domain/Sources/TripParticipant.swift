//
//  TripParticipant.swift
//  Domain
//

/// 여행에 참여한 사람 하나.
public struct TripParticipant: Equatable, Sendable {
    public let memberID: Int64
    public let nickname: String
    public let profile: MemberProfile
    public let role: TripRole

    public init(memberID: Int64, nickname: String, profile: MemberProfile, role: TripRole) {
        self.memberID = memberID
        self.nickname = nickname
        self.profile = profile
        self.role = role
    }
}
