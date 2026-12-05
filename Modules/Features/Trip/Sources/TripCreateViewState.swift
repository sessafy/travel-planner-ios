//
//  TripCreateViewState.swift
//  Trip
//

/// 여행 만들기 화면의 처음 값. 지역·날짜 피커가 붙기 전까지 선택 칸은 이 값을 그대로 보여 준다.
public struct TripCreateViewState: Hashable, Sendable {
    public init(
        name: String,
        province: String,
        city: String,
        startDateText: String,
        endDateText: String,
        durationText: String
    ) {
        self.name = name
        self.province = province
        self.city = city
        self.startDateText = startDateText
        self.endDateText = endDateText
        self.durationText = durationText
    }

    public let name: String
    /// 시·도. "강원".
    public let province: String
    /// 시·군·구. "강릉".
    public let city: String
    /// "12.27 (일)".
    public let startDateText: String
    public let endDateText: String
    /// "2박 3일".
    public let durationText: String
}
