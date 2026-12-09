//
//  TripSummary.swift
//  Domain
//

/// 내 여행 목록의 한 줄.
public struct TripSummary: Equatable, Sendable {
    public let id: TripID
    public let title: String
    public let region: Region
    public let startDate: LocalDate
    public let endDate: LocalDate
    public let phase: TripPhase
    /// 여행 기간이 지났다. 목록에서는 맨 뒤에 온다.
    public let isEnded: Bool

    public init(
        id: TripID,
        title: String,
        region: Region,
        startDate: LocalDate,
        endDate: LocalDate,
        phase: TripPhase,
        isEnded: Bool
    ) {
        self.id = id
        self.title = title
        self.region = region
        self.startDate = startDate
        self.endDate = endDate
        self.phase = phase
        self.isEnded = isEnded
    }
}
