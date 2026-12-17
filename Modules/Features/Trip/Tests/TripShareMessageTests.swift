//
//  TripShareMessageTests.swift
//  TripTests
//

import Testing
@testable import Trip

@Suite("카카오톡 공유 메시지")
struct TripShareMessageTests {
    @Test
    func invitation_초대상태_초대링크를실음() {
        let invite = TripInviteViewState.sample

        let message = TripShareMessage.invitation(invite)

        #expect(message.link == invite.inviteLink)
        #expect(message.buttonTitle == "여행 참여하기")
    }

    @Test
    func invitation_초대상태_제목과카드요약을본문에씀() {
        let invite = TripInviteViewState.sample

        let message = TripShareMessage.invitation(invite)

        #expect(message.text == "'\(invite.title)' 여행에 같이 가요!\n\(invite.cardSummary)")
    }

    @Test
    func confirmedSchedule_확정여행_초대링크와일정요약() {
        let trip = TripDetailViewState.sample
        let invite = TripInviteViewState.sample(for: trip.id)

        let message = TripShareMessage.confirmedSchedule(trip: trip, invite: invite)

        #expect(message.link == invite.inviteLink)
        #expect(message.text == "'\(trip.title)' 여행 일정이 확정됐어요\n\(TripConfirmedSummary.tripText(for: trip))")
    }
}
