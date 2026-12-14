//
//  TripCandidatePickerRuleTests.swift
//  TripTests
//

import Domain
import Testing
@testable import Trip

@Suite("후보 선택 행 규칙")
struct TripCandidatePickerRuleTests {
    private static func candidate(name: String, likes: Int = 0, dislikes: Int = 0) -> TripCandidate {
        TripCandidate(
            id: PlaceCandidateID(test: name),
            name: name,
            scheduledDays: [1],
            address: "",
            proposer: "",
            memo: nil,
            likeCount: likes,
            dislikeCount: dislikes,
            myReaction: nil,
            reactionGroup: nil
        )
    }

    private static let day = TripScheduleDay(
        id: "day1",
        title: "첫째 날",
        dateText: "12.27",
        places: [TripSchedulePlace(id: "place-anmok", name: "안목해변 카페거리", address: "")]
    )

    @Test
    func isScheduled_그날일정에같은이름_참() {
        #expect(TripCandidatePickerRule.isScheduled(Self.candidate(name: "안목해변 카페거리"), in: Self.day))
    }

    @Test
    func isScheduled_그날일정에없는이름_거짓() {
        #expect(!TripCandidatePickerRule.isScheduled(Self.candidate(name: "오죽헌"), in: Self.day))
    }

    @Test
    func isScheduled_날짜없음_거짓() {
        #expect(!TripCandidatePickerRule.isScheduled(Self.candidate(name: "안목해변 카페거리"), in: nil))
    }

    @Test
    func shownReaction_별로가더많음_별로수() {
        let shown = TripCandidatePickerRule.shownReaction(for: Self.candidate(name: "a", likes: 1, dislikes: 2))

        #expect(shown.reaction == .dislike)
        #expect(shown.count == 2)
    }

    @Test
    func shownReaction_좋아요별로같음_좋아요수() {
        let shown = TripCandidatePickerRule.shownReaction(for: Self.candidate(name: "a", likes: 1, dislikes: 1))

        #expect(shown.reaction == .like)
        #expect(shown.count == 1)
    }
}
