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
    func init_끝난여행_단계와상관없이ended() {
        let state = HomeViewState(nickname: nil, trips: [
            .fixture(isEnded: true),
            .fixture(id: TripID(TripFixtureValue.confirmedTrip), phase: .confirmed, isEnded: true),
        ])

        #expect(state.trips.map(\.status) == [.ended, .ended])
    }

    @Test
    func init_진행중_단계대로태그가나온다() {
        let state = HomeViewState(nickname: nil, trips: [
            .fixture(phase: .collecting),
            .fixture(id: TripID(TripFixtureValue.confirmedTrip), phase: .confirmed),
        ])

        #expect(state.trips.map(\.status) == [.collecting, .confirmed])
    }

    @Test
    func init_인원_카드에멤버수와최대인원이담긴다() throws {
        let trip = TripSummary.fixture(memberCount: Count.members, maxMemberCount: Count.max)
        let state = HomeViewState(nickname: nil, trips: [trip])

        let card = try #require(state.trips.first)
        #expect(card.memberCount == Count.members)
        #expect(card.maxMemberCount == Count.max)
    }

    @Test
    func init_섞인출발일_출발일빠른순으로놓는다() {
        let state = HomeViewState(nickname: nil, trips: [
            .fixture(id: TripID(1), startDate: .fixture(2027, 2, 3), endDate: .fixture(2027, 2, 6)),
            .fixture(id: TripID(2), startDate: .fixture(2026, 12, 27), endDate: .fixture(2026, 12, 29)),
            .fixture(id: TripID(3), startDate: .fixture(2027, 1, 10), endDate: .fixture(2027, 1, 11), phase: .confirmed),
        ])

        #expect(state.trips.map(\.id) == [TripID(2), TripID(3), TripID(1)])
    }

    @Test
    func init_끝난여행_출발일이빨라도맨뒤에놓는다() {
        let state = HomeViewState(nickname: nil, trips: [
            .fixture(id: TripID(1), startDate: .fixture(2026, 11, 15), endDate: .fixture(2026, 11, 15), isEnded: true),
            .fixture(id: TripID(2), startDate: .fixture(2027, 1, 10), endDate: .fixture(2027, 1, 11)),
            .fixture(id: TripID(3), startDate: .fixture(2026, 10, 1), endDate: .fixture(2026, 10, 2), isEnded: true),
            .fixture(id: TripID(4), startDate: .fixture(2026, 12, 27), endDate: .fixture(2026, 12, 29)),
        ])

        #expect(state.trips.map(\.id) == [TripID(4), TripID(2), TripID(3), TripID(1)])
    }

    @Test
    func init_같은출발일_서버순서를지킨다() {
        let ids: [Int64] = [3, 1, 2]
        let state = HomeViewState(nickname: nil, trips: ids.map { .fixture(id: TripID($0)) })

        #expect(state.trips.map(\.id) == ids.map(TripID.init))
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
    func summary_당일치기_날짜를한번만쓴다() {
        let day = LocalDate.fixture(2026, 11, 15)
        let trip = TripSummary.fixture(startDate: day, endDate: day)

        #expect(HomeViewState.summary(of: trip) == "강원 강릉 · 11.15")
    }

    @Test
    func init_닉네임_그대로담는다() {
        #expect(HomeViewState(nickname: "구름", trips: [TripSummary]()).nickname == "구름")
    }
}

private enum Count {
    static let members = 3
    static let max = 4
}
