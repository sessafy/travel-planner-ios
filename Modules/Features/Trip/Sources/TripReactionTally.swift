//
//  TripReactionTally.swift
//  Trip
//

import Domain

/// 반응 완료(7.4) 통계 카드의 숫자(계획 D10·D11).
///
/// 내 좋아요·별로 수는 방금 남긴 반응으로 세고, 멤버 응답 인원은 서버 반응 현황에서 받는다.
struct TripReactionTally: Equatable, Sendable {
    /// - Parameters:
    ///   - reactions: 후보 식별자별 내 반응. 반응하지 않은 후보는 들어 있지 않다.
    ///   - status: 서버 반응 현황. 아직 읽지 못했으면 `nil` 이고 멤버 응답 칸을 비운다.
    init(reactions: [PlaceCandidateID: TripReaction], status: ReactionStatus?) {
        likeCount = reactions.values.count { $0 == .like }
        dislikeCount = reactions.values.count { $0 == .dislike }
        respondedMemberCount = status?.respondedMemberCount
        memberCount = status?.memberCount
    }

    let likeCount: Int
    let dislikeCount: Int
    /// 모든 후보에 반응한 멤버 수. 현황을 읽기 전이면 `nil`.
    let respondedMemberCount: Int?
    /// 여행 멤버 수(나 포함). 현황을 읽기 전이면 `nil`.
    let memberCount: Int?
}
