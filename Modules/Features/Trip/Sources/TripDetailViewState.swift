//
//  TripDetailViewState.swift
//  Trip
//

import TripInterface

/// 여행 상세 화면이 그리는 값.
///
/// Domain 엔티티가 생기기 전까지 화면은 이 표시용 값만 받는다. 문자열은 이미 사람이 읽는 형태다.
public struct TripDetailViewState: Hashable, Sendable {
    public init(
        id: TripID,
        title: String,
        regionSummary: String,
        status: TripStatus,
        periodSummary: String,
        candidates: [TripCandidate],
        scheduleDays: [TripScheduleDay]
    ) {
        self.id = id
        self.title = title
        self.regionSummary = regionSummary
        self.status = status
        self.periodSummary = periodSummary
        self.candidates = candidates
        self.scheduleDays = scheduleDays
    }

    public let id: TripID
    public let title: String
    /// "강원 강릉 · 2박 3일".
    public let regionSummary: String
    public let status: TripStatus
    /// "2026.12.27 (일) - 12.29 (화) · 3/4명".
    public let periodSummary: String
    public let candidates: [TripCandidate]
    public let scheduleDays: [TripScheduleDay]
}
