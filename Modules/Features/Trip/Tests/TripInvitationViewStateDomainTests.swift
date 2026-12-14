//
//  TripInvitationViewStateDomainTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

@Suite("TripInvitationViewState+Domain")
struct TripInvitationViewStateDomainTests {
    private let state = TripInvitationViewState(preview: .fixture(), calendar: TripCalendar.seoul)

    @Test
    func init_지역과기간_화면문구() {
        #expect(state.region == "강원 강릉")
        #expect(state.dateRangeWithWeekday == "12.27 (일) - 12.29 (화)")
    }

    @Test
    func init_인원과후보수_그대로() {
        #expect(state.memberCount == TripFixtureValue.memberCount)
        #expect(state.capacity == TripFixtureValue.maxMemberCount)
        #expect(state.candidateCount == TripFixtureValue.candidateCount)
    }

    @Test
    func init_초대자_계획자닉네임() {
        #expect(state.inviterNickname == "여행가는구름")
        #expect(state.tripID == TripID(TripFixtureValue.trip))
    }
}
