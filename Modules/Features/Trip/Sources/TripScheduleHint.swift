//
//  TripScheduleHint.swift
//  Trip
//

import Foundation

/// 일정 탭 아래 안내 문구를 만든다.
///
/// 장소가 하나도 없는 날이 있으면 그날을 먼저 알리고, 확정 후 순서를 바꿀 수 없다는 규칙을 항상 붙인다.
///
///     빈 날 없음  → "확정하면 순서를 바꿀 수 없어요"
///     셋째 날 빔 → "셋째 날 일정이 비어 있어요 · 확정하면 순서를 바꿀 수 없어요"
enum TripScheduleHint {
    /// 모든 날이 비었는지. 비었으면 확정할 수 없어 상세가 확정 버튼을 끄고 `confirmRequirement` 를 보인다(5.2).
    static func isScheduleEmpty(_ days: [TripScheduleDay]) -> Bool {
        days.allSatisfy(\.places.isEmpty)
    }

    /// 모든 날이 비었을 때 확정 버튼 위 안내.
    static var confirmRequirement: String {
        String(localized: "일정을 1곳 이상 넣으면 확정할 수 있어요", bundle: .module)
    }

    static func text(for days: [TripScheduleDay]) -> String {
        let rule = String(localized: "확정하면 순서를 바꿀 수 없어요", bundle: .module)
        let emptyDays = days.filter(\.places.isEmpty).map(\.title)
        guard !emptyDays.isEmpty else { return rule }

        let dayList = emptyDays.formatted(.list(type: .and, width: .narrow))
        let emptyNotice = String(localized: "\(dayList) 일정이 비어 있어요", bundle: .module)
        return String(localized: "\(emptyNotice) · \(rule)", bundle: .module, comment: "빈 날 안내와 확정 규칙을 잇는 형식")
    }
}
