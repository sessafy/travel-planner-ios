//
//  Components.Schemas.ReactionStatusResponse+Domain.swift
//  Data
//

import Domain
import Networking

/// 멤버 닉네임·프로필과 후보 이름은 상세·후보 목록에 있어 옮기지 않는다.
/// 멤버별 반응은 반응 현황 탭의 아바타 링(좋아요·별로·미응답)에 쓰여 옮긴다.
extension Components.Schemas.ReactionStatusResponse {
    func toDomain() -> ReactionStatus {
        ReactionStatus(
            memberCount: Int(memberCount),
            respondedMemberCount: Int(respondedMemberCount),
            members: members.map {
                MemberReactionProgress(
                    memberID: $0.memberId,
                    reactedCount: Int($0.reactedCount),
                    hasResponded: $0.responded
                )
            },
            candidates: candidates.map {
                CandidateReactionSummary(
                    candidateID: PlaceCandidateID($0.candidateId),
                    group: $0.group.toDomain(),
                    memberReactions: $0.reactions.map { reaction in
                        MemberPlaceReaction(memberID: reaction.memberId, reaction: reaction._type.toDomain())
                    }
                )
            }
        )
    }
}

extension Components.Schemas.CandidateReactionResponse.GroupPayload {
    /// 생성 enum 은 닫혀 있어 새 값이 오면 디코딩이 먼저 실패한다(상세 전체가 `.unavailable`).
    func toDomain() -> ReactionGroup {
        switch self {
        case .allLike:
            .allLike
        case .majorityLike:
            .majorityLike
        case .split:
            .split
        case .dislike:
            .dislike
        case .none:
            .none
        }
    }
}

extension Components.Schemas.MemberReactionResponse._TypePayload {
    func toDomain() -> PlaceReaction {
        switch self {
        case .like:
            .like
        case .dislike:
            .dislike
        }
    }
}
