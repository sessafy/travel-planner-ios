//
//  TripDetailViewState+Reactions.swift
//  Trip
//

import Domain

extension TripDetailViewState {
    /// 후보의 내 반응과 수를 `reactions` 로 바꾼 사본. `reactions` 에 없는 후보와 다른 값은 그대로다.
    func applyingMyReactions(_ reactions: [PlaceCandidateID: TripReaction]) -> TripDetailViewState {
        TripDetailViewState(
            id: id,
            title: title,
            regionSummary: regionSummary,
            region: region,
            dateRange: dateRange,
            status: status,
            periodSummary: periodSummary,
            candidates: candidates.map { candidate in
                reactions[candidate.id].map(candidate.applyingMyReaction) ?? candidate
            },
            scheduleDays: scheduleDays,
            members: members,
            capacity: capacity,
            isPlanner: isPlanner
        )
    }
}

extension TripCandidate {
    /// 내 반응과 좋아요·별로 수를 바꾼 사본. 묶음과 멤버별 반응은 서버가 정하므로 그대로 둔다.
    func applyingMyReaction(_ reaction: TripReaction) -> TripCandidate {
        TripCandidate(
            id: id,
            name: name,
            scheduledDays: scheduledDays,
            address: address,
            proposer: proposer,
            memo: memo,
            likeCount: count(of: .like, showing: reaction),
            dislikeCount: count(of: .dislike, showing: reaction),
            myReaction: reaction,
            reactionGroup: reactionGroup,
            memberReactions: memberReactions
        )
    }
}
