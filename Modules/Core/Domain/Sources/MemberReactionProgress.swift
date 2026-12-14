//
//  MemberReactionProgress.swift
//  Domain
//

/// 멤버 한 명의 반응 진행.
public struct MemberReactionProgress: Equatable, Sendable {
    public let memberID: Int64
    /// 반응한 후보 수.
    public let reactedCount: Int
    /// 모든 후보에 반응했다. 후보가 늘면 다시 false 가 된다.
    public let hasResponded: Bool

    public init(memberID: Int64, reactedCount: Int, hasResponded: Bool) {
        self.memberID = memberID
        self.reactedCount = reactedCount
        self.hasResponded = hasResponded
    }
}
