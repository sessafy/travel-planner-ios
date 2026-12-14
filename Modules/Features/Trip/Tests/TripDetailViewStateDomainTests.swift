//
//  TripDetailViewStateDomainTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

@Suite("TripDetailViewState+Domain")
struct TripDetailViewStateDomainTests {
    private let state = TripDetailViewState(
        detail: .fixture(),
        candidates: PlaceCandidateList.fixture().candidates,
        status: .fixture(),
        calendar: TripCalendar.seoul
    )

    @Test
    func init_헤더문구_지역과기간과인원() {
        #expect(state.regionSummary == "강원 강릉 · 2박 3일")
        #expect(state.periodSummary == "2026.12.27 (일) - 12.29 (화) · 2/4명")
    }

    @Test
    func init_일정_아직비어있음() {
        #expect(state.scheduleDays.isEmpty)
    }

    @Test
    func init_참여자_멤버로옮긴다() {
        #expect(state.members.map(\.nickname) == ["여행가는구름", "바다좋아"])
    }

    @Test
    func init_응답여부_현황의멤버id로맞춘다() {
        #expect(state.members.map(\.hasResponded) == [true, false])
    }

    @Test
    func init_현황에없는멤버_응답안함() {
        let status = ReactionStatus.fixture(members: [])
        let state = TripDetailViewState(
            detail: .fixture(),
            candidates: [],
            status: status,
            calendar: TripCalendar.seoul
        )

        #expect(state.members.allSatisfy { !$0.hasResponded })
    }

    @Test
    func init_후보_순서를지킨다() {
        #expect(state.candidates.map(\.name) == ["강릉 중앙시장", "안목해변 카페거리"])
    }

    @Test
    func init_후보묶음_현황의후보id로맞춘다() {
        #expect(state.candidates.map(\.reactionGroup) == [.allLike, nil])
    }

    @Test
    func init_탈퇴한제안자_제안자없음() {
        let candidate = PlaceCandidate.fixture(suggester: nil)
        let state = TripDetailViewState(
            detail: .fixture(),
            candidates: [candidate],
            status: nil,
            calendar: TripCalendar.seoul
        )

        #expect(state.candidates.first?.displayProposer == "탈퇴한 회원")
    }

    @Test
    func init_계획자_isPlanner() {
        #expect(state.isPlanner)
    }

    @Test
    func init_동행자_isPlanner아님() {
        let state = TripDetailViewState(
            detail: .fixture(myRole: .companion),
            candidates: [],
            status: nil,
            calendar: TripCalendar.seoul
        )

        #expect(!state.isPlanner)
    }

    @Test
    func init_확정_확정상태() {
        let confirmed = TripDetailViewState(
            detail: .fixture(phase: .confirmed),
            candidates: [],
            status: nil,
            calendar: TripCalendar.seoul
        )

        #expect(confirmed.status == .confirmed)
    }
}
