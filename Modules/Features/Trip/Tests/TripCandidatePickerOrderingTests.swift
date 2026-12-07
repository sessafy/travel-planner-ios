//
//  TripCandidatePickerOrderingTests.swift
//  TripTests
//

import Testing
@testable import Trip

@Suite("후보 선택 정렬")
struct TripCandidatePickerOrderingTests {
    private static func candidate(_ id: String, likes: Int, dislikes: Int) -> TripCandidate {
        TripCandidate(
            id: id,
            name: id,
            dayNumber: 1,
            address: "",
            proposer: "",
            memo: nil,
            likeCount: likes,
            dislikeCount: dislikes,
            myReaction: nil
        )
    }

    @Test
    func sorted_좋아요다름_좋아요내림차순() {
        let candidates = [Self.candidate("a", likes: 1, dislikes: 0), Self.candidate("b", likes: 3, dislikes: 0)]

        #expect(TripCandidatePickerOrdering.sorted(candidates).map(\.id) == ["b", "a"])
    }

    @Test
    func sorted_좋아요같음_별로오름차순() {
        let candidates = [Self.candidate("a", likes: 1, dislikes: 2), Self.candidate("b", likes: 1, dislikes: 0)]

        #expect(TripCandidatePickerOrdering.sorted(candidates).map(\.id) == ["b", "a"])
    }

    @Test
    func sorted_완전동률_원래순서유지() {
        let candidates = [
            Self.candidate("a", likes: 1, dislikes: 1),
            Self.candidate("b", likes: 1, dislikes: 1),
            Self.candidate("c", likes: 1, dislikes: 1),
        ]

        #expect(TripCandidatePickerOrdering.sorted(candidates).map(\.id) == ["a", "b", "c"])
    }
}
