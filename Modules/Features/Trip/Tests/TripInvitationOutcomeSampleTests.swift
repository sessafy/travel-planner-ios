//
//  TripInvitationOutcomeSampleTests.swift
//  TripTests
//

import Testing
@testable import Trip

@Suite("초대 코드 샘플 판정")
struct TripInvitationOutcomeSampleTests {
    @Test
    func sample_참여가능코드_초대진입() {
        #expect(TripInvitationOutcome.sample(for: TripInvitationOutcome.openSampleCode) == .open(.sample))
    }

    @Test
    func sample_확정코드_읽기전용일정() {
        #expect(TripInvitationOutcome.sample(for: TripInvitationOutcome.confirmedSampleCode) == .confirmed(.sample))
    }

    @Test
    func sample_인원초과코드_full() {
        #expect(TripInvitationOutcome.sample(for: TripInvitationOutcome.fullSampleCode) == .unavailable(.full))
    }

    @Test
    func sample_삭제코드_tripDeleted() {
        let outcome = TripInvitationOutcome.sample(for: TripInvitationOutcome.deletedSampleCode)
        #expect(outcome == .unavailable(.tripDeleted))
    }

    @Test
    func sample_오프라인코드_network() {
        #expect(TripInvitationOutcome.sample(for: TripInvitationOutcome.offlineSampleCode) == .unavailable(.network))
    }

    @Test(arguments: ["UNKNOWN", "k7q2mx", ""])
    func sample_알수없는코드_invalidLink(code: String) {
        #expect(TripInvitationOutcome.sample(for: code) == .unavailable(.invalidLink))
    }

    @Test
    func sampleCodes_서로겹치지않음() {
        #expect(Set(TripInvitationOutcome.sampleCodes).count == TripInvitationOutcome.sampleCodes.count)
    }

    @Test
    func sample_참여가능코드_상세샘플과같은여행() {
        let state = TripInvitationViewState.sample
        #expect(state.tripID == TripDetailViewState.sample.id)
        #expect(state.candidateCount == 5)
        #expect(state.memberCount == 3)
        #expect(state.capacity == 4)
    }
}
