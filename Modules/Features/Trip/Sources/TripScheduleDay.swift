//
//  TripScheduleDay.swift
//  Trip
//

/// 일정 탭의 하루. 표시용 값이다.
public struct TripScheduleDay: Identifiable, Hashable, Sendable {
    public init(id: Int, title: String, dateText: String, places: [TripSchedulePlace]) {
        self.id = id
        self.title = title
        self.dateText = dateText
        self.places = places
    }

    /// DAY 번호(1부터). 일정 추가 요청의 경로 값이기도 하다.
    public let id: Int
    /// "첫째 날"처럼 몇째 날인지 나타내는 이름.
    public let title: String
    /// "12.27"처럼 선택된 탭에서만 이름 뒤에 붙는 날짜.
    public let dateText: String
    public let places: [TripSchedulePlace]
}
