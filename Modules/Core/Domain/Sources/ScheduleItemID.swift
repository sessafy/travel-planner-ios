//
//  ScheduleItemID.swift
//  Domain
//

/// 일정 항목 식별자. 서버의 `scheduleItemId`(64비트 정수)를 감싼다.
///
/// 같은 후보가 여러 날·같은 날에 여러 번 들어갈 수 있어 후보 id 로는 항목을 가를 수 없다.
public struct ScheduleItemID: Hashable, Sendable {
    public init(_ rawValue: Int64) {
        self.rawValue = rawValue
    }

    public let rawValue: Int64
}
