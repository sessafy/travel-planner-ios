//
//  TripReactionCategory.swift
//  Trip
//

import Foundation

/// 반응 현황 탭의 필터 분류. 후보 하나는 많아야 한 분류에 든다.
///
/// 분류 기준은 서버가 정한다(`TripReactionCategory(group:)`). 앱은 판정하지 않는다.
public enum TripReactionCategory: CaseIterable, Hashable, Sendable {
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

    /// 반응 현황 필터. `category` 가 `nil` 이면 전체를 원래 순서대로 돌려준다.
    static func candidates(_ candidates: [TripCandidate], matching category: Self?) -> [TripCandidate] {
        guard let category else { return candidates }
        return candidates.filter { $0.reactionGroup == category }
    }
}
