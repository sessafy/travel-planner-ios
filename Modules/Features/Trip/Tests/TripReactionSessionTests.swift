//
//  TripReactionSessionTests.swift
//  TripTests
//

import Domain
import Testing
@testable import Trip

@Suite("후보 반응 진행")
struct TripReactionSessionTests {
    /// 아직 반응하지 않은 후보 셋.
    private static let candidates = ["a", "b", "c"].map { candidate(id: $0, myReaction: nil) }

    @Test
    func init_첫후보부터시작() {
        let session = TripReactionSession(candidates: Self.candidates)
        #expect(session.current?.id == Self.candidates.first?.id)
        #expect(session.position == 1)
        #expect(session.total == Self.candidates.count)
        #expect(!session.isFinished)
    }

    @Test
    func init_이미남긴반응을가져옴() {
        let session = TripReactionSession(candidates: Self.ownCandidates)
        #expect(session.reactions == [Self.ownCandidates[0].id: .like])
    }

    @Test
    func react_반응기록후다음후보() {
        var session = TripReactionSession(candidates: Self.candidates)
        session.react(.dislike)
        #expect(session.reactions[Self.candidates[0].id] == .dislike)
        #expect(session.current?.id == Self.candidates[1].id)
        #expect(session.position == 2)
    }

    @Test
    func react_마지막후보_끝남() {
        var session = TripReactionSession(candidates: Self.candidates)
        for _ in Self.candidates {
            session.react(.like)
        }
        #expect(session.isFinished)
        #expect(session.current == nil)
        #expect(session.position == Self.candidates.count)
    }

    @Test
    func react_끝난뒤_무시() {
        var session = TripReactionSession(candidates: Self.candidates)
        for _ in Self.candidates {
            session.react(.like)
        }
        let finished = session
        session.react(.dislike)
        #expect(session == finished)
    }

    @Test
    func restart_첫후보로돌아가고반응유지() {
        var session = TripReactionSession(candidates: Self.candidates)
        for _ in Self.candidates {
            session.react(.like)
        }
        let reactions = session.reactions
        session.restart()
        #expect(!session.isFinished)
        #expect(session.position == 1)
        #expect(session.reactions == reactions)
    }

    @Test
    func react_다시반응_덮어씀() {
        var session = TripReactionSession(candidates: Self.candidates)
        session.react(.like)
        session.restart()
        session.react(.dislike)
        #expect(session.reactions[Self.candidates[0].id] == .dislike)
    }

    @Test
    func init_후보없음_바로끝남() {
        var session = TripReactionSession(candidates: [])
        #expect(session.isFinished)
        session.restart()
        #expect(session.isFinished)
    }

    @Test
    func currentReaction_restart뒤기존반응() {
        var session = TripReactionSession(candidates: Self.ownCandidates)
        session.restart()
        #expect(session.currentReaction == .like)
    }

    @Test
    func currentReaction_반응없는후보_nil() {
        let session = TripReactionSession(candidates: Self.ownCandidates)
        #expect(session.currentReaction == nil)
    }

    @Test
    func currentReaction_restart뒤_방금남긴반응() {
        var session = TripReactionSession(candidates: Self.candidates)
        session.react(.dislike)
        session.react(.like)
        session.restart()
        #expect(session.currentReaction == .dislike)
    }

    @Test
    func currentReaction_끝남_nil() {
        var session = TripReactionSession(candidates: Self.ownCandidates)
        session.react(.like)
        #expect(session.isFinished)
        #expect(session.currentReaction == nil)
    }

    @Test
    func init_반응한후보는건너뜀() {
        let session = TripReactionSession(candidates: Self.ownCandidates)
        #expect(session.current?.id == Self.ownCandidates[1].id)
        #expect(session.total == 1)
    }

    @Test
    func restart_모든후보를다시보임() {
        var session = TripReactionSession(candidates: Self.ownCandidates)
        session.react(.like)
        session.restart()
        #expect(session.total == Self.ownCandidates.count)
        #expect(session.current?.id == Self.ownCandidates[0].id)
    }

    @Test
    func restore_지나간카드_지금카드를두고맨뒤로() {
        var session = TripReactionSession(candidates: Self.candidates)
        session.react(.like)
        session.restore(Self.candidates[0].id, to: nil)
        #expect(session.current?.id == Self.candidates[1].id)
        #expect(session.position == 1)
        session.react(.like)
        session.react(.like)
        #expect(session.current?.id == Self.candidates[0].id)
    }

    @Test
    func restore_끝난뒤_그카드로돌아감() {
        var session = TripReactionSession(candidates: Self.candidates)
        for _ in Self.candidates {
            session.react(.like)
        }
        session.restore(Self.candidates[1].id, to: nil)
        #expect(!session.isFinished)
        #expect(session.current?.id == Self.candidates[1].id)
        #expect(session.reactions[Self.candidates[1].id] == nil)
    }

    @Test
    func hasReactedToAll_모두반응한뒤restart_유지() {
        var session = TripReactionSession(candidates: Self.ownCandidates)
        #expect(!session.hasReactedToAll)
        session.react(.like)
        session.restart()
        #expect(!session.isFinished)
        #expect(session.hasReactedToAll)
    }

    @Test
    func remove_지나간카드_지금카드유지() {
        var session = TripReactionSession(candidates: Self.candidates)
        session.react(.like)
        session.remove(Self.candidates[0].id)
        #expect(session.current?.id == Self.candidates[1].id)
        #expect(session.position == 1)
        #expect(session.total == 2)
        #expect(session.reactions.isEmpty)
    }

    @Test
    func remove_지금카드_다음카드() {
        var session = TripReactionSession(candidates: Self.candidates)
        session.remove(Self.candidates[0].id)
        #expect(session.current?.id == Self.candidates[1].id)
        #expect(session.position == 1)
    }

    /// 샘플 데이터와 무관하게 `currentReaction` 을 보려고 반응을 직접 정한 후보.
    private static let ownCandidates = [
        candidate(id: "liked", myReaction: .like),
        candidate(id: "unrated", myReaction: nil),
    ]

    private static func candidate(id: String, myReaction: TripReaction?) -> TripCandidate {
        TripCandidate(
            id: PlaceCandidateID(test: id),
            name: id,
            scheduledDays: [1],
            address: "",
            proposer: "",
            memo: nil,
            likeCount: 0,
            dislikeCount: 0,
            myReaction: myReaction,
            reactionGroup: nil
        )
    }
}
