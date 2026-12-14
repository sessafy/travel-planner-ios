//
//  ReactionStatus.swift
//  Domain
//

/// 여행의 반응 현황. 멤버별 응답 여부와 후보별 반응 묶음이다.
///
/// 멤버 닉네임·프로필과 후보 이름은 상세·후보 목록에 이미 있어 옮기지 않는다.
public struct ReactionStatus: Equatable, Sendable {
    public let memberCount: Int
    public let respondedMemberCount: Int
    public let members: [MemberReactionProgress]
    public let candidates: [CandidateReactionSummary]

    public init(
        memberCount: Int,
        respondedMemberCount: Int,
        members: [MemberReactionProgress],
        candidates: [CandidateReactionSummary]
    ) {
        self.memberCount = memberCount
        self.respondedMemberCount = respondedMemberCount
        self.members = members
        self.candidates = candidates
    }
}
