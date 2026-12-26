//
//  TripConfirmEligibilityTests.swift
//  TripTests
//

import Testing
@testable import Trip
import TripInterface

@Suite("확정 가능 여부")
struct TripConfirmEligibilityTests {
    private static func state(memberCount: Int, hasResponded: Bool = true) -> TripDetailViewState {
        let sample = TripDetailViewState.sample
        return TripDetailViewState(
            id: sample.id,
            title: sample.title,
            regionSummary: sample.regionSummary,
            region: sample.region,
            dateRange: sample.dateRange,
            status: sample.status,
            periodSummary: sample.periodSummary,
            candidates: sample.candidates,
            scheduleDays: sample.scheduleDays,
            members: (0 ..< memberCount).map { TripMember(id: "m\($0)", nickname: "m\($0)", hasResponded: hasResponded) },
            capacity: sample.capacity,
            isPlanner: sample.isPlanner
        )
    }

    @Test
    func route_동행자1명_확정불가시트() {
        let state = Self.state(memberCount: 1)

        #expect(TripConfirmEligibility.route(for: state) == .confirmUnavailable(id: state.id))
    }

    @Test(arguments: [true, false])
    func route_동행자2명_날수와미응답여부를실은확정확인시트(hasResponded: Bool) {
        let state = Self.state(memberCount: 2, hasResponded: hasResponded)

        #expect(TripConfirmEligibility.route(for: state) == .confirmSchedule(
            id: state.id,
            dayCount: state.scheduleDays.count,
            hasUnresponded: !hasResponded
        ))
    }
}
