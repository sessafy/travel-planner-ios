//
//  TripSchedulePlace.swift
//  Trip
//

/// 일정 탭의 장소 한 곳. 표시용 값이다.
public struct TripSchedulePlace: Identifiable, Hashable, Sendable {
    public init(id: String, name: String, address: String) {
        self.id = id
        self.name = name
        self.address = address
    }

    public let id: String
    public let name: String
    public let address: String
}
