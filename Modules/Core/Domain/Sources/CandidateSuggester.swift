//
//  CandidateSuggester.swift
//  Domain
//

/// 장소 후보를 제안한 사람.
public struct CandidateSuggester: Equatable, Sendable {
    public let memberID: Int64
    public let nickname: String

    public init(memberID: Int64, nickname: String) {
        self.memberID = memberID
        self.nickname = nickname
    }
}
