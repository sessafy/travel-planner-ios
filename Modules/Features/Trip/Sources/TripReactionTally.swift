//
//  TripReactionTally.swift
//  Trip
//

/// 반응 완료(7.4) 통계 카드의 숫자(계획 D10·D11).
struct TripReactionTally: Equatable, Sendable {
    /// - Parameters:
    ///   - reactions: 후보 식별자별 내 반응. 반응하지 않은 후보는 들어 있지 않다.
    ///   - members: 여행 멤버. 응답한 인원과 전체 인원을 센다(나를 따로 더하지 않는다).
    init(reactions: [String: TripReaction], members: [TripMember]) {
        likeCount = reactions.values.count { $0 == .like }
        dislikeCount = reactions.values.count { $0 == .dislike }
        respondedMemberCount = members.count(where: \.hasResponded)
        memberCount = members.count
    }

    let likeCount: Int
    let dislikeCount: Int
    let respondedMemberCount: Int
    let memberCount: Int
}
