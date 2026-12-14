//
//  TripReactionCategory+Domain.swift
//  Trip
//

import Domain

extension TripReactionCategory {
    /// 서버 묶음을 필터 분류로 바꾼다. 반응이 없으면(`.none`) 어느 분류에도 들지 않는다(`nil`).
    init?(group: ReactionGroup) {
        switch group {
        case .allLike:
            self = .allLike
        case .majorityLike:
            self = .majority
        case .split:
            self = .split
        case .dislike:
            self = .mostlyDislike
        case .none:
            return nil
        }
    }
}
