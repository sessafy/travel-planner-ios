//
//  TripDetailViewStateDomainTests.swift
//  TripTests
//

import DesignSystem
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
        schedule: .fixture(),
        calendar: TripCalendar.seoul
    )

    @Test
    func init_헤더문구_지역과기간과인원() {
        #expect(state.regionSummary == "강원 강릉 · 2박 3일")
        #expect(state.periodSummary == "2026.12.27 (일) - 12.29 (화) · 2/4명")
    }

    @Test
    func init_멤버별반응_후보에멤버id로옮긴다() throws {
        let status = ReactionStatus.fixture(candidates: [
            CandidateReactionSummary(
                candidateID: PlaceCandidateID(TripFixtureValue.candidate),
                group: .split,
                memberReactions: [
                    MemberPlaceReaction(memberID: TripFixtureValue.planner, reaction: .like),
                    MemberPlaceReaction(memberID: TripFixtureValue.companion, reaction: .dislike),
                ]
            ),
        ])
        let state = TripDetailViewState(
            detail: .fixture(),
            candidates: PlaceCandidateList.fixture().candidates,
            status: status,
            schedule: nil,
            calendar: TripCalendar.seoul
        )

        let candidate = try #require(state.candidates.first)
        #expect(candidate.memberReactions == [
            String(TripFixtureValue.planner): .like,
            String(TripFixtureValue.companion): .dislike,
        ])
    }

    @Test
    func init_현황에없는후보_멤버별반응비어있음() {
        #expect(state.candidates.last?.memberReactions.isEmpty == true)
    }

    /// 시안 순서(단색 6가지 다음 캐릭터 6가지)가 서버 아이콘 순서와 같다.
    @Test
    func avatar_모든프로필아이콘_같은순서의아바타() {
        #expect(MemberProfile.allCases.map(AppAvatar.init(profile:)) == AppAvatar.allChoices)
    }

    @Test
    func init_캐릭터프로필멤버_캐릭터아바타() {
        let state = TripDetailViewState(
            detail: .fixture(participants: [.fixture(profile: .charTiti)]),
            candidates: [],
            status: nil,
            schedule: nil,
            calendar: TripCalendar.seoul
        )
        #expect(state.members.first?.avatar == .character(.wink))
    }

    @Test
    func init_일정_빈날까지DAY번호로옮긴다() {
        #expect(state.scheduleDays.map(\.id) == [1, 2, 3])
        #expect(state.scheduleDays.map(\.places.count) == [2, 0, 0])
    }

    @Test
    func init_일정_제목과날짜문구() {
        #expect(state.scheduleDays.map(\.title) == ["첫째 날", "둘째 날", "셋째 날"])
        #expect(state.scheduleDays.map(\.dateText) == ["12.27", "12.28", "12.29"])
    }

    @Test
    func init_일정장소_주소없으면nil() {
        let places = state.scheduleDays.first?.places ?? []
        #expect(places.map(\.address) == ["강원 강릉시 금성로 21", nil])
    }

    @Test
    func init_일정없음_날이없다() {
        let state = TripDetailViewState(
            detail: .fixture(),
            candidates: [],
            status: nil,
            schedule: nil,
            calendar: TripCalendar.seoul
        )
        #expect(state.scheduleDays.isEmpty)
    }

    @Test
    func title_열하루이상_DAY번호() {
        #expect(TripScheduleDay.title(forDay: 10) == "열째 날")
        #expect(TripScheduleDay.title(forDay: 11) == "DAY 11")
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
            schedule: nil,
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
            schedule: nil,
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
            schedule: nil,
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
            schedule: nil,
            calendar: TripCalendar.seoul
        )

        #expect(confirmed.status == .confirmed)
    }
}
