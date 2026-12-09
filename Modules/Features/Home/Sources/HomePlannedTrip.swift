//
//  HomePlannedTrip.swift
//  Home
//

import Domain

/// 홈 "계획 중인 여행" 카드 하나. 표시용 값이다.
public struct HomePlannedTrip: Identifiable, Hashable, Sendable {
    public init(id: TripID, title: String, summary: String, isEnded: Bool) {
        self.id = id
        self.title = title
        self.summary = summary
        self.isEnded = isEnded
    }

    public let id: TripID
    public let title: String
    /// "강원 강릉 · 12.27 - 12.29".
    public let summary: String
    /// 여행 기간이 지났다. 카드에 "끝남" 태그를 단다.
    public let isEnded: Bool
}
