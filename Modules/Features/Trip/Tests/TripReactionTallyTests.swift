//
//  TripReactionTallyTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

@Suite("반응 완료 통계")
struct TripReactionTallyTests {
    @Test
    func init_좋아요별로를셈() {
        let tally = TripReactionTally(
            reactions: [
                PlaceCandidateID(test: "a"): .like,
                PlaceCandidateID(test: "b"): .like,
                PlaceCandidateID(test: "c"): .like,
                PlaceCandidateID(test: "d"): .dislike,
                PlaceCandidateID(test: "e"): .dislike,
            ],
            status: nil
        )
        #expect(tally.likeCount == 3)
        #expect(tally.dislikeCount == 2)
    }

    @Test
    func init_반응없는후보_세지않음() {
        var session = TripReactionSession(candidates: TripDetailViewState.sample.candidates)
        session.react(.like)
        let tally = TripReactionTally(reactions: session.reactions, status: nil)
        // 안목의 기존 좋아요, 경포의 기존 별로, 방금 셋째 후보에 남긴 좋아요로 5곳 중 3개만 센다.
        #expect(tally.likeCount + tally.dislikeCount == 3)
    }

    @Test
    func init_반응현황_응답인원과전체인원() {
        let tally = TripReactionTally(reactions: [:], status: .fixture(memberCount: 3, respondedMemberCount: 2))
        #expect(tally.respondedMemberCount == 2)
        #expect(tally.memberCount == 3)
    }

    @Test
    func init_현황없음_멤버응답모름() {
        let tally = TripReactionTally(reactions: [:], status: nil)
        #expect(tally.respondedMemberCount == nil)
        #expect(tally.memberCount == nil)
    }
}
