//
//  HomePlannedTrip.swift
//  Home
//

import TripInterface

/// 홈 "계획 중인 여행" 카드 하나. 표시용 값이다.
public struct HomePlannedTrip: Identifiable, Hashable, Sendable {
    public init(id: TripID, title: String, summary: String, memberSummary: String) {
        self.id = id
        self.title = title
        self.summary = summary
        self.memberSummary = memberSummary
    }

    public let id: TripID
    public let title: String
    /// "강원 강릉 · 12.27 - 12.29".
    public let summary: String
    /// "4/4명".
    public let memberSummary: String
}
