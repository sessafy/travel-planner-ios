//
//  TripSchedulePlace.swift
//  Trip
//

import Domain

/// 일정 탭의 장소 한 곳. 표시용 값이다.
///
/// 같은 후보가 한 날에 두 번 들어갈 수 있어 후보 id 가 아니라 일정 항목 id 로 가른다.
public struct TripSchedulePlace: Identifiable, Hashable, Sendable {
    public init(id: ScheduleItemID, name: String, address: String?) {
        self.id = id
        self.name = name
        self.address = address
    }

    public let id: ScheduleItemID
    public let name: String
    /// 없으면 주소 줄을 그리지 않는다.
    public let address: String?
}
