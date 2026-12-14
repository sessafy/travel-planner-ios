//
//  Candidate+Fixtures.swift
//  DomainTesting
//

import Domain

public extension PlaceCandidate {
    static func fixture(
        id: PlaceCandidateID = PlaceCandidateID(TripFixtureValue.candidate),
        name: String = "강릉 중앙시장",
        address: String? = "강원 강릉시 금성로 21",
        memo: String? = nil,
        suggester: CandidateSuggester? = CandidateSuggester(memberID: TripFixtureValue.planner, nickname: "여행가는구름"),
        likeCount: Int = 1,
        dislikeCount: Int = 0,
        myReaction: PlaceReaction? = nil,
        scheduledDays: [Int] = []
    ) -> PlaceCandidate {
        PlaceCandidate(
            id: id,
            name: name,
            address: address,
            memo: memo,
            suggester: suggester,
            likeCount: likeCount,
            dislikeCount: dislikeCount,
            myReaction: myReaction,
            scheduledDays: scheduledDays
        )
    }
}

public extension PlaceCandidateList {
    /// 후보 둘(중앙시장, 안목해변).
    static func fixture(
        candidates: [PlaceCandidate] = [
            .fixture(),
            .fixture(
                id: PlaceCandidateID(TripFixtureValue.secondCandidate),
                name: "안목해변 카페거리",
                address: nil,
                suggester: CandidateSuggester(memberID: TripFixtureValue.companion, nickname: "바다좋아"),
                likeCount: 0
            ),
        ],
        hiddenCount: Int = 0
    ) -> PlaceCandidateList {
        PlaceCandidateList(candidates: candidates, hiddenCount: hiddenCount)
    }
}

public extension ReactionStatus {
    /// 계획자만 모두 반응했고, 첫 후보는 모두 좋아요, 둘째는 반응 없음.
    static func fixture(
        memberCount: Int = TripFixtureValue.memberCount,
        respondedMemberCount: Int = 1,
        members: [MemberReactionProgress] = [
            MemberReactionProgress(memberID: TripFixtureValue.planner, reactedCount: TripFixtureValue.candidateCountInList, hasResponded: true),
            MemberReactionProgress(memberID: TripFixtureValue.companion, reactedCount: 0, hasResponded: false),
        ],
        candidates: [CandidateReactionSummary] = [
            CandidateReactionSummary(candidateID: PlaceCandidateID(TripFixtureValue.candidate), group: .allLike),
            CandidateReactionSummary(candidateID: PlaceCandidateID(TripFixtureValue.secondCandidate), group: .none),
        ]
    ) -> ReactionStatus {
        ReactionStatus(
            memberCount: memberCount,
            respondedMemberCount: respondedMemberCount,
            members: members,
            candidates: candidates
        )
    }
}
