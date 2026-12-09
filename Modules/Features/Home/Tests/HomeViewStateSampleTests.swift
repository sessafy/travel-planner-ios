//
//  HomeViewStateSampleTests.swift
//  HomeTests
//

@testable import Home
import Testing
import TripInterface

/// 홈 카드·행이 push 하는 여행 식별자가 딥링크로도 같은 상세를 가리키는지 확인한다.
@Suite("HomeViewState 샘플")
struct HomeViewStateSampleTests {
    private let ids = HomeViewState.sample.plannedTrips.map(\.id) + HomeViewState.sample.confirmedTrips.map(\.id)

    @Test("샘플 여행 식별자는 모두 다르다")
    func sample_tripIDs_areUnique() {
        #expect(Set(ids).count == ids.count)
    }

    @Test
    func isEmpty_emptySample_참() {
        #expect(HomeViewState.emptySample.isEmpty)
    }

    @Test
    func isEmpty_sample_거짓() {
        #expect(!HomeViewState.sample.isEmpty)
    }

    @Test("샘플 여행 식별자는 trips 딥링크로 같은 상세가 된다")
    func sample_tripIDs_roundTripThroughDeepLink() {
        for id in ids {
            #expect(TripRoute(pathComponents: [PathComponent.trips, String(id.rawValue)]) == .detail(id: id))
        }
    }
}

private enum PathComponent {
    static let trips = "trips"
}
