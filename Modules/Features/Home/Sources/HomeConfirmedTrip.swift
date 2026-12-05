//
//  HomeConfirmedTrip.swift
//  Home
//

import TripInterface

/// 홈 "확정된 여행" 행 하나. 표시용 값이다.
public struct HomeConfirmedTrip: Identifiable, Hashable, Sendable {
    public init(id: TripID, title: String, summary: String) {
        self.id = id
        self.title = title
        self.summary = summary
    }

    public let id: TripID
    public let title: String
    /// "경북 경주 · 01.10 - 01.11 · 장소 7곳".
    public let summary: String
}
