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
}
