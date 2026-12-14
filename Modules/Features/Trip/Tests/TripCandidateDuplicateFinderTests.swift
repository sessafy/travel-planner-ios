//
//  TripCandidateDuplicateFinderTests.swift
//  TripTests
//

import Domain
import Testing
@testable import Trip

@Suite("같은 이름 후보 판정")
struct TripCandidateDuplicateFinderTests {
    private static let candidates = [candidate(id: "a", name: "강릉 중앙시장"), candidate(id: "b", name: "Cafe Bora")]

    private static func candidate(id: String, name: String) -> TripCandidate {
        TripCandidate(
            id: PlaceCandidateID(test: id),
            name: name,
            scheduledDays: [1],
            address: "",
            proposer: "",
            memo: nil,
            likeCount: 0,
            dislikeCount: 0,
            myReaction: nil,
            reactionGroup: nil
        )
    }

    @Test
    func match_같은이름_그후보() {
        #expect(TripCandidateDuplicateFinder.match(name: "강릉 중앙시장", in: Self.candidates)?.name == "강릉 중앙시장")
    }

    @Test
    func match_앞뒤공백_무시하고일치() {
        #expect(TripCandidateDuplicateFinder.match(name: "  강릉 중앙시장\n", in: Self.candidates)?.name == "강릉 중앙시장")
    }

    @Test
    func match_대소문자다름_무시하고일치() {
        #expect(TripCandidateDuplicateFinder.match(name: "cafe BORA", in: Self.candidates)?.name == "Cafe Bora")
    }

    @Test
    func match_다른이름_nil() {
        #expect(TripCandidateDuplicateFinder.match(name: "경포해변", in: Self.candidates) == nil)
    }

    @Test
    func match_빈문자열_nil() {
        #expect(TripCandidateDuplicateFinder.match(name: "   ", in: Self.candidates) == nil)
    }

    @Test
    func match_띄어쓰기다름_무시하고일치() {
        #expect(TripCandidateDuplicateFinder.match(name: "강릉중앙시장", in: Self.candidates)?.name == "강릉 중앙시장")
    }

    @Test
    func match_특수문자다름_무시하고일치() {
        #expect(TripCandidateDuplicateFinder.match(name: "강릉 중앙-시장!", in: Self.candidates)?.name == "강릉 중앙시장")
    }

    @Test
    func match_기호만_nil() {
        #expect(TripCandidateDuplicateFinder.match(name: " !·? ", in: Self.candidates) == nil)
    }

    @Test
    func match_주소가같아도이름다름_nil() {
        let candidates = [Self.candidate(id: "a", name: "강릉 중앙시장")]

        #expect(TripCandidateDuplicateFinder.match(name: "중앙시장 닭강정", in: candidates) == nil)
    }
}
