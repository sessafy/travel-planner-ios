//
//  TripReactionCategoryTests.swift
//  TripTests
//

import Domain
import Testing
@testable import Trip

@Suite("반응 분류")
struct TripReactionCategoryTests {
    @Test(arguments: [
        (ReactionGroup.allLike, TripReactionCategory?.some(.allLike)),
        (.majorityLike, .majority),
        (.split, .split),
        (.dislike, .mostlyDislike),
        (.none, nil),
    ])
    func initGroup_서버묶음_같은분류(group: ReactionGroup, expected: TripReactionCategory?) {
        #expect(TripReactionCategory(group: group) == expected)
    }

    @Test(arguments: TripReactionCategory.allCases)
    func candidates_시안샘플_분류마다한개(category: TripReactionCategory) {
        let result = TripReactionCategory.candidates(TripDetailViewState.sample.candidates, matching: category)

        #expect(result.count == 1)
    }

    @Test
    func candidates_필터없음_전체를원래순서로() {
        let result = TripReactionCategory.candidates(Self.candidates, matching: nil)

        #expect(result.map(\.name) == ["a", "b", "c"])
    }

    @Test
    func candidates_분류필터_그분류만원래순서로() {
        let result = TripReactionCategory.candidates(Self.candidates, matching: .mostlyDislike)

        #expect(result.map(\.name) == ["a", "c"])
    }

    private static let candidates = [
        candidate("a", group: .mostlyDislike),
        candidate("b", group: .allLike),
        candidate("c", group: .mostlyDislike),
    ]

    private static func candidate(_ id: String, group: TripReactionCategory?) -> TripCandidate {
        TripCandidate(
            id: PlaceCandidateID(test: id),
            name: id,
            scheduledDays: [1],
            address: "",
            proposer: "",
            memo: nil,
            likeCount: 0,
            dislikeCount: 0,
            myReaction: nil,
            reactionGroup: group
        )
    }
}
