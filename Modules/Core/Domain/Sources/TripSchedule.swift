//
//  TripSchedule.swift
//  Domain
//

/// 여행 일정. DAY 1 부터 마지막 날까지, 장소가 없는 날도 포함한다.
public struct TripSchedule: Equatable, Sendable {
    public let days: [ScheduleDay]

    public init(days: [ScheduleDay]) {
        self.days = days
    }

    /// 모든 날이 비었는지.
    public var isEmpty: Bool {
        days.allSatisfy(\.items.isEmpty)
    }
}
