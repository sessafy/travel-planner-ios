//
//  TripInviteViewStateSampleTests.swift
//  TripTests
//

import Domain
import Testing
@testable import Trip

@Suite("초대 샘플")
struct TripInviteViewStateSampleTests {
    @Test
    func sampleFor_상세샘플식별자_상세와같은인원() {
        let invite = TripInviteViewState.sample(for: TripDetailViewState.sample.id)

        #expect(invite.memberSummary == "3/4명 · 1자리 남음")
    }

    @Test
    func newlyCreatedSample_서버식별자_그식별자로나혼자() {
        let id = TripID(InviteTestValue.serverTripID)

        let invite = TripInviteViewState.newlyCreatedSample(for: id)

        #expect(invite.id == id)
        #expect(invite.memberSummary == TripInviteViewState.sample.memberSummary)
    }

    @Test
    func memberSummary_정원참_남은자리없이인원만() {
        #expect(TripInviteViewState.memberSummary(memberCount: 4, capacity: 4) == "4/4명")
    }
}

/// 샘플 식별자와 겹치지 않는, 서버가 줬다고 가정한 여행 식별자.
private enum InviteTestValue {
    static let serverTripID: Int64 = 999
}
