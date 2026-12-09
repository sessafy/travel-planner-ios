//
//  HomeConfirmedTrip.swift
//  Home
//

import Domain

/// 홈 "확정된 여행" 행 하나. 표시용 값이다.
public struct HomeConfirmedTrip: Identifiable, Hashable, Sendable {
    public init(id: TripID, title: String, summary: String, isEnded: Bool) {
        self.id = id
        self.title = title
        self.summary = summary
        self.isEnded = isEnded
    }

    public let id: TripID
    public let title: String
    /// "경북 경주 · 01.10 - 01.11".
    public let summary: String
    /// 여행 기간이 지났다. 태그가 "확정" 대신 "끝남" 이다.
    public let isEnded: Bool
}
