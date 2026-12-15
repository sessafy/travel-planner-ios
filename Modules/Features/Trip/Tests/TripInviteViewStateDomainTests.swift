//
//  TripInviteViewStateDomainTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

@Suite("TripInviteViewState+Domain")
struct TripInviteViewStateDomainTests {
    private let state = TripInviteViewState(detail: .fixture(), scheme: "travelplanner")

    @Test
    func init_여행요약_이름지역기간() {
        #expect(state.tripSummary == "강릉 바다 보러 가자 · 강원 강릉 · 12.27 - 12.29")
    }

    @Test
    func init_인원요약_참여자수와남은자리() {
        #expect(state.memberSummary == "2/4명 · 2자리 남음")
    }

    @Test
    func init_코드와링크_서버코드로만든다() {
        #expect(state.inviteCode == "K7Q2MX")
        #expect(state.inviteLink == "travelplanner://invite/K7Q2MX")
    }

    @Test
    func init_카드요약_지역기간멤버() {
        #expect(state.cardSummary == "강원 강릉 · 12.27 - 12.29 · 멤버 2/4명")
    }

    @Test
    func init_남은자리_정원에서참여자를뺀수() {
        #expect(state.remainingSeats == 2)
    }

    @Test
    func init_정원참_남은자리0() {
        let detail = TripDetail.fixture(maxMemberCount: 2)

        #expect(TripInviteViewState(detail: detail, scheme: "travelplanner").remainingSeats == 0)
    }

    @Test
    func memberSummary_정원참_남은자리없이인원만() {
        #expect(TripInviteViewState.memberSummary(memberCount: 4, capacity: 4) == "4/4명")
    }

    @Test
    func init_정원참_인원만() {
        let detail = TripDetail.fixture(maxMemberCount: 2)

        #expect(TripInviteViewState(detail: detail, scheme: "travelplanner").memberSummary == "2/2명")
    }
}
