//
//  HomeViewStateDomainTests.swift
//  HomeTests
//

import Domain
import DomainTesting
@testable import Home
import Testing

@Suite("HomeViewState+Domain")
struct HomeViewStateDomainTests {
    @Test
    func init_끝난여행_isEnded가태그로나온다() {
        let state = HomeViewState(nickname: nil, trips: [
            .fixture(isEnded: true),
            .fixture(id: TripID(TripFixtureValue.confirmedTrip), phase: .confirmed, isEnded: true),
        ])

        #expect(state.plannedTrips.map(\.isEnded) == [true])
        #expect(state.confirmedTrips.map(\.isEnded) == [true])
    }

    @Test
    func init_섞인순서_섹션안에서서버순서를지킨다() {
        let ids: [Int64] = [3, 1, 2]
        let state = HomeViewState(nickname: nil, trips: ids.map { .fixture(id: TripID($0)) })

        #expect(state.plannedTrips.map(\.id) == ids.map(TripID.init))
    }

    @Test
    func summary_지역과기간_점과하이픈형식() {
        let trip = TripSummary.fixture(
            startDate: .fixture(2026, 12, 27),
            endDate: .fixture(2027, 1, 2)
        )

        #expect(HomeViewState.summary(of: trip) == "강원 강릉 · 12.27 - 01.02")
    }

    @Test
    func init_닉네임_그대로담는다() {
        #expect(HomeViewState(nickname: "구름", trips: []).nickname == "구름")
    }
}
