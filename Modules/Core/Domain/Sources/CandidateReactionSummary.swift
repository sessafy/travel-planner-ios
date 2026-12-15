//
//  CandidateReactionSummary.swift
//  Domain
//

/// 후보 하나의 반응 묶음.
public struct CandidateReactionSummary: Equatable, Sendable {
    public let candidateID: PlaceCandidateID
    public let group: ReactionGroup
    /// 멤버별 반응. 반응하지 않은 멤버는 들어 있지 않다.
    public let memberReactions: [MemberPlaceReaction]

    public init(candidateID: PlaceCandidateID, group: ReactionGroup, memberReactions: [MemberPlaceReaction] = []) {
        self.candidateID = candidateID
        self.group = group
        self.memberReactions = memberReactions
    }
}
