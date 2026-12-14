//
//  Schedule+Fixtures.swift
//  DomainTesting
//

import Domain

public extension ScheduleItem {
    static func fixture(
        id: ScheduleItemID = ScheduleItemID(TripFixtureValue.scheduleItem),
        candidateID: PlaceCandidateID = PlaceCandidateID(TripFixtureValue.candidate),
        name: String = "강릉 중앙시장",
        address: String? = "강원 강릉시 금성로 21"
    ) -> ScheduleItem {
        ScheduleItem(id: id, candidateID: candidateID, name: name, address: address)
    }
}

public extension TripSchedule {
    /// 강릉 여행(12.27~12.29) 3일. 1일차에 장소 둘(중앙시장, 안목해변), 2·3일차는 비었다.
    /// 다른 모양은 `TripSchedule(days:)` 로 직접 만든다.
    static func fixture() -> TripSchedule {
        TripSchedule(days: [
            ScheduleDay(day: 1, date: TripFixtureValue.gangneungStart, items: [
                .fixture(),
                .fixture(
                    id: ScheduleItemID(TripFixtureValue.secondScheduleItem),
                    candidateID: PlaceCandidateID(TripFixtureValue.secondCandidate),
                    name: "안목해변 카페거리",
                    address: nil
                ),
            ]),
            ScheduleDay(day: DayNumber.second, date: TripFixtureValue.gangneungSecondDay, items: []),
            ScheduleDay(day: DayNumber.third, date: TripFixtureValue.gangneungEnd, items: []),
        ])
    }

    /// 강릉 여행 3일, 모두 비었다.
    static let emptyFixture = TripSchedule(days: [
        ScheduleDay(day: 1, date: TripFixtureValue.gangneungStart, items: []),
        ScheduleDay(day: DayNumber.second, date: TripFixtureValue.gangneungSecondDay, items: []),
        ScheduleDay(day: DayNumber.third, date: TripFixtureValue.gangneungEnd, items: []),
    ])
}

private enum DayNumber {
    static let second = 2
    static let third = 3
}
