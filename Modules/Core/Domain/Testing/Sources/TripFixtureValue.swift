//
//  TripFixtureValue.swift
//  DomainTesting
//

import Domain

/// 여행 픽스처가 쓰는 값. 공개 함수의 기본 인자가 쓰고, 테스트가 같은 값으로 비교할 수 있게 공개한다.
public enum TripFixtureValue {
    /// 계획 중인 여행(`TripSummary.fixture()`, `TripDetail.fixture()`).
    public static let trip: Int64 = 101
    /// 확정된 여행(`TripSummary.fixtures` 의 두 번째).
    public static let confirmedTrip: Int64 = 102
    /// 계획자 회원.
    public static let planner: Int64 = 7
    /// 동행자 회원.
    public static let companion: Int64 = 8
    /// 첫 장소 후보(`PlaceCandidate.fixture()`).
    public static let candidate: Int64 = 301
    /// 둘째 장소 후보(`PlaceCandidateList.fixture()` 의 두 번째).
    public static let secondCandidate: Int64 = 302
    /// 첫 일정 항목(`TripSchedule.fixture()` 1일차 첫 장소).
    public static let scheduleItem: Int64 = 401
    /// 둘째 일정 항목(`TripSchedule.fixture()` 1일차 둘째 장소).
    public static let secondScheduleItem: Int64 = 402
    /// `PlaceCandidateList.fixture()` 의 후보 수.
    public static let candidateCountInList = 2
    public static let maxMemberCount = 4
    /// 초대 미리보기의 지금 인원.
    public static let memberCount = 2
    /// 초대 미리보기의 장소 후보 수.
    public static let candidateCount = 5

    public static let gangneungStart = LocalDate.fixture(Day.year, Day.december, Day.gangneungStart)
    /// 강릉 여행의 둘째 날.
    public static let gangneungSecondDay = LocalDate.fixture(Day.year, Day.december, Day.gangneungSecondDay)
    public static let gangneungEnd = LocalDate.fixture(Day.year, Day.december, Day.gangneungEnd)
    public static let gyeongjuStart = LocalDate.fixture(Day.nextYear, Day.january, Day.gyeongjuStart)
    public static let gyeongjuEnd = LocalDate.fixture(Day.nextYear, Day.january, Day.gyeongjuEnd)

    private enum Day {
        static let year = 2026
        static let nextYear = 2027
        static let december = 12
        static let january = 1
        static let gangneungStart = 27
        static let gangneungSecondDay = 28
        static let gangneungEnd = 29
        static let gyeongjuStart = 10
        static let gyeongjuEnd = 11
    }
}
