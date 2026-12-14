//
//  CandidateReactionSummary.swift
//  Domain
//

/// 후보 하나의 반응 묶음.
public struct CandidateReactionSummary: Equatable, Sendable {
    public let candidateID: PlaceCandidateID
    public let group: ReactionGroup

    public init(candidateID: PlaceCandidateID, group: ReactionGroup) {
        self.candidateID = candidateID
        self.group = group
    }
}
