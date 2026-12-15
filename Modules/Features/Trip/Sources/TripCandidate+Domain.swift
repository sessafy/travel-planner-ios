//
//  TripCandidate+Domain.swift
//  Trip
//

import Domain

extension TripCandidate {
    /// 서버 후보와 반응 묶음으로 표시용 후보를 만든다. 묶음·멤버별 반응은 반응 현황에서 후보 id 로 맞춘다.
    init(
        _ candidate: PlaceCandidate,
        group: TripReactionCategory?,
        memberReactions: [MemberPlaceReaction] = []
    ) {
        self.init(
            id: candidate.id,
            name: candidate.name,
            scheduledDays: candidate.scheduledDays,
            address: candidate.address,
            proposer: candidate.suggester?.nickname,
            memo: candidate.memo,
            likeCount: candidate.likeCount,
            dislikeCount: candidate.dislikeCount,
            myReaction: candidate.myReaction.map(TripReaction.init),
            reactionGroup: group,
            memberReactions: memberReactions.reduce(into: [:]) { result, reaction in
                result[String(reaction.memberID)] = TripReaction(reaction.reaction)
            }
        )
    }
}

extension TripReaction {
    init(_ reaction: PlaceReaction) {
        switch reaction {
        case .like:
            self = .like
        case .dislike:
            self = .dislike
        }
    }

    var placeReaction: PlaceReaction {
        switch self {
        case .like:
            .like
        case .dislike:
            .dislike
        }
    }
}
