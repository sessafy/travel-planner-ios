//
//  Components.Schemas.ReactionStatusResponse+Domain.swift
//  Data
//

import Domain
import Networking

/// 멤버 닉네임·프로필, 후보 이름·반응 목록은 상세·후보 목록에 있어 옮기지 않는다.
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
                CandidateReactionSummary(candidateID: PlaceCandidateID($0.candidateId), group: $0.group.toDomain())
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
