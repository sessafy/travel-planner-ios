//
//  TripReactionCategoryTests.swift
//  TripTests
//

import Testing
@testable import Trip

@Suite("반응 분류")
struct TripReactionCategoryTests {
    @Test
    func classify_전원좋아요별로없음_모두좋아요() {
        #expect(TripReactionCategory.classify(likes: 3, dislikes: 0, memberCount: 3) == .allLike)
    }

    @Test
    func classify_별로가더많음_별로많음() {
        #expect(TripReactionCategory.classify(likes: 0, dislikes: 2, memberCount: 3) == .mostlyDislike)
    }

    @Test
    func classify_좋아요별로같음_의견갈림() {
        #expect(TripReactionCategory.classify(likes: 1, dislikes: 1, memberCount: 3) == .split)
    }

    @Test
    func classify_좋아요가과반_과반() {
        #expect(TripReactionCategory.classify(likes: 2, dislikes: 0, memberCount: 3) == .majority)
    }

    @Test
    func classify_좋아요가과반미만_분류없음() {
        #expect(TripReactionCategory.classify(likes: 1, dislikes: 0, memberCount: 3) == nil)
    }

    @Test
    func classify_반응없음_분류없음() {
        #expect(TripReactionCategory.classify(likes: 0, dislikes: 0, memberCount: 0) == nil)
    }

    @Test(arguments: TripReactionCategory.allCases)
    func classify_시안샘플_분류마다한개(category: TripReactionCategory) {
        let state = TripDetailViewState.sample
        let count = state.candidates.count {
            TripReactionCategory.classify($0, memberCount: state.members.count) == category
        }

        #expect(count == 1)
    }

    @Test
    func candidates_필터없음_전체를원래순서로() {
        let candidates = [
            Self.candidate("a", likes: 0, dislikes: 2),
            Self.candidate("b", likes: 3, dislikes: 0),
            Self.candidate("c", likes: 1, dislikes: 2),
        ]

        let result = TripReactionCategory.candidates(candidates, matching: nil, memberCount: 3)

        #expect(result.map(\.id) == ["a", "b", "c"])
    }

    @Test
    func candidates_분류필터_그분류만원래순서로() {
        let candidates = [
            Self.candidate("a", likes: 0, dislikes: 2),
            Self.candidate("b", likes: 3, dislikes: 0),
            Self.candidate("c", likes: 1, dislikes: 2),
        ]

        let result = TripReactionCategory.candidates(candidates, matching: .mostlyDislike, memberCount: 3)

        #expect(result.map(\.id) == ["a", "c"])
    }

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
}
