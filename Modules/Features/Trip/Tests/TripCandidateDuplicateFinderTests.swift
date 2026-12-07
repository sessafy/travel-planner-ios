//
//  TripCandidateDuplicateFinderTests.swift
//  TripTests
//

import Testing
@testable import Trip

@Suite("같은 이름 후보 판정")
struct TripCandidateDuplicateFinderTests {
    private static let candidates = [candidate(id: "a", name: "강릉 중앙시장"), candidate(id: "b", name: "Cafe Bora")]

    private static func candidate(id: String, name: String) -> TripCandidate {
        TripCandidate(
            id: id,
            name: name,
            dayNumber: 1,
            address: "",
            proposer: "",
            memo: nil,
            likeCount: 0,
            dislikeCount: 0,
            myReaction: nil
        )
    }

    @Test
    func match_같은이름_그후보() {
        #expect(TripCandidateDuplicateFinder.match(name: "강릉 중앙시장", in: Self.candidates)?.id == "a")
    }

    @Test
    func match_앞뒤공백_무시하고일치() {
        #expect(TripCandidateDuplicateFinder.match(name: "  강릉 중앙시장\n", in: Self.candidates)?.id == "a")
    }

    @Test
    func match_대소문자다름_무시하고일치() {
        #expect(TripCandidateDuplicateFinder.match(name: "cafe BORA", in: Self.candidates)?.id == "b")
    }

    @Test
    func match_다른이름_nil() {
        #expect(TripCandidateDuplicateFinder.match(name: "경포해변", in: Self.candidates) == nil)
    }

    @Test
    func match_빈문자열_nil() {
        #expect(TripCandidateDuplicateFinder.match(name: "   ", in: Self.candidates) == nil)
    }
}
