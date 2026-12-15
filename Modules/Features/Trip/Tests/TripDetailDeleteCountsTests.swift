//
//  TripDetailDeleteCountsTests.swift
//  TripTests
//

import Domain
import Testing
@testable import Trip

/// 삭제 확인 팝업이 읽는 후보·멤버 수(`TripDetailView.deleteCounts(_:)`).
///
/// 팝업은 띄운 뒤에도 이 함수로 상세 상태를 다시 읽어 새로 고친 수를 보인다.
@MainActor
@Suite("TripDetailView.deleteCounts")
struct TripDetailDeleteCountsTests {
    @Test
    func deleteCounts_읽은상태_후보와멤버수() {
        let state = TripDetailLoadState.loaded(makeState(candidateCount: 1, memberCount: 1), isRefreshing: false)

        #expect(TripDetailView.deleteCounts(state) == .init(candidates: 1, members: 1))
    }

    @Test
    func deleteCounts_새로고침중_그상태의수() {
        let state = TripDetailLoadState.loaded(makeState(candidateCount: 2, memberCount: 1), isRefreshing: true)

        #expect(TripDetailView.deleteCounts(state) == .init(candidates: 2, members: 1))
    }

    /// 팝업은 그릴 때마다 지금 상태로 다시 부른다. 새로 고침으로 수가 바뀌면 결과도 따라 바뀐다.
    @Test
    func deleteCounts_새로고침뒤_바뀐수() {
        let before = TripDetailLoadState.loaded(makeState(candidateCount: 1, memberCount: 1), isRefreshing: true)
        let after = TripDetailLoadState.loaded(makeState(candidateCount: 3, memberCount: 2), isRefreshing: false)

        let counts = [before, after].map(TripDetailView.deleteCounts)

        #expect(counts == [.init(candidates: 1, members: 1), .init(candidates: 3, members: 2)])
    }

    @Test
    func deleteCounts_읽는중_0() {
        #expect(TripDetailView.deleteCounts(.loading) == .init(candidates: 0, members: 0))
    }

    @Test
    func deleteCounts_읽기실패_0() {
        #expect(TripDetailView.deleteCounts(.failed(.unavailable)) == .init(candidates: 0, members: 0))
    }

    /// 샘플에서 후보·멤버를 앞에서부터 잘라 수를 정한다. 기대값은 테스트에 직접 적는다.
    private func makeState(candidateCount: Int, memberCount: Int) -> TripDetailViewState {
        let sample = TripDetailViewState.sample
        return TripDetailViewState(
            id: sample.id,
            title: sample.title,
            regionSummary: sample.regionSummary,
            region: sample.region,
            dateRange: sample.dateRange,
            status: sample.status,
            periodSummary: sample.periodSummary,
            candidates: Array(sample.candidates.prefix(candidateCount)),
            scheduleDays: sample.scheduleDays,
            members: Array(sample.members.prefix(memberCount)),
            capacity: sample.capacity,
            isPlanner: sample.isPlanner
        )
    }
}
