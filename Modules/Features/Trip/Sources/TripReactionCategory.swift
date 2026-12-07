//
//  TripReactionCategory.swift
//  Trip
//

import Foundation

/// 반응 현황 탭의 필터 분류. 후보 하나는 많아야 한 분류에 든다.
enum TripReactionCategory: CaseIterable, Hashable {
    case allLike
    case majority
    case split
    case mostlyDislike

    var title: String {
        switch self {
        case .allLike: String(localized: "모두 좋아요", bundle: .module)
        case .majority: String(localized: "과반", bundle: .module)
        case .split: String(localized: "의견 갈림", bundle: .module)
        case .mostlyDislike: String(localized: "별로 많음", bundle: .module)
        }
    }

    /// 좋아요·별로 수와 멤버 수로 분류한다. 어느 분류에도 들지 않으면 `nil`(전체에만 센다).
    ///
    /// 판정 순서가 규칙이다. 앞 조건이 맞으면 뒤는 보지 않는다.
    /// 서버가 분류를 내려 주면 그 값으로 바꾼다.
    static func classify(likes: Int, dislikes: Int, memberCount: Int) -> Self? {
        if likes == memberCount, dislikes == 0, likes > 0 {
            return .allLike
        }
        if dislikes > likes {
            return .mostlyDislike
        }
        if likes > 0, dislikes > 0, likes == dislikes {
            return .split
        }
        if likes * Rule.majorityFactor > memberCount {
            return .majority
        }
        return nil
    }

    static func classify(_ candidate: TripCandidate, memberCount: Int) -> Self? {
        classify(likes: candidate.likeCount, dislikes: candidate.dislikeCount, memberCount: memberCount)
    }

    /// 반응 현황 필터. `category` 가 `nil` 이면 전체를 원래 순서대로 돌려준다.
    static func candidates(
        _ candidates: [TripCandidate],
        matching category: Self?,
        memberCount: Int
    ) -> [TripCandidate] {
        guard let category else { return candidates }
        return candidates.filter { classify($0, memberCount: memberCount) == category }
    }

    private enum Rule {
        /// 좋아요가 멤버 수의 절반을 넘는지 볼 때 곱하는 값.
        static let majorityFactor = 2
    }
}
