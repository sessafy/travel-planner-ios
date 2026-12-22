//
//  TripDetailPart.swift
//  Trip
//

import Domain

/// 여행 상세를 이루는 네 읽기. 변경 알림이 오면 바뀔 수 있는 것만 다시 읽는다.
struct TripDetailPart: OptionSet, Sendable {
    let rawValue: Int

    static let trip = TripDetailPart(rawValue: 1 << 0)
    static let candidates = TripDetailPart(rawValue: 1 << 1)
    static let reactionStatus = TripDetailPart(rawValue: 1 << 2)
    static let schedule = TripDetailPart(rawValue: 1 << 3)
    static let all: TripDetailPart = [.trip, .candidates, .reactionStatus, .schedule]

    /// `change` 뒤에 여행 `id` 의 상세에서 옛 값이 될 수 있는 부분. 다른 여행이거나 상세와 무관하면 비어 있다.
    static func stale(after change: TripChange, in id: TripID) -> TripDetailPart {
        switch change {
        case .updated(id):
            // 기간을 줄이면 일정이 지워지고 후보의 DAY 도 바뀐다. 확정하면 일정에 없는 후보가 숨는다.
            .all
        case .candidatesChanged(id):
            // 후보를 지우면 일정에서도 빠지고, 이름을 고치면 일정의 이름도 바뀐다.
            [.candidates, .reactionStatus, .schedule]
        case .reactionChanged(id):
            [.candidates, .reactionStatus]
        case .scheduleChanged(id):
            // 후보 행이 자기가 들어간 DAY 를 보인다. 후보와 현황은 id 로 맞추므로 늘 함께 읽는다.
            // 후보만 새로 읽으면 그사이 더해진 후보가 현황에 없어 반응이 비어 보인다.
            [.candidates, .reactionStatus, .schedule]
        case .created, .updated, .deleted, .left, .joined, .candidatesChanged, .reactionChanged, .scheduleChanged:
            []
        }
    }
}
