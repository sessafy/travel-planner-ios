//
//  ScheduleDay.swift
//  Domain
//

/// 일정의 하루. DAY 번호는 1부터다.
public struct ScheduleDay: Equatable, Sendable {
    /// DAY 번호(1부터). 서버 경로 파라미터로도 쓴다.
    public let day: Int
    public let date: LocalDate
    /// 그날의 장소. 순서대로다.
    public let items: [ScheduleItem]

    public init(day: Int, date: LocalDate, items: [ScheduleItem]) {
        self.day = day
        self.date = date
        self.items = items
    }
}
