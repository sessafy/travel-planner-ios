//
//  TripCandidateCountTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

@Suite("TripCandidate 먼저 바꿔 보이는 반응 수")
struct TripCandidateCountTests {
    private let liked = TripCandidate(.fixture(likeCount: 2, dislikeCount: 1, myReaction: .like), group: nil)

    @Test
    func count_바꾸지않음_서버수() {
        #expect(liked.count(of: .like, showing: .like) == 2)
        #expect(liked.count(of: .dislike, showing: .like) == 1)
    }

    @Test
    func count_반대로바꿈_한쪽줄고한쪽늘어남() {
        #expect(liked.count(of: .like, showing: .dislike) == 1)
        #expect(liked.count(of: .dislike, showing: .dislike) == 2)
    }

    @Test
    func count_반응지움_줄어듦() {
        #expect(liked.count(of: .like, showing: nil) == 1)
    }
}
