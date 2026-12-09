//
//  PreviewTripRepository.swift
//  Trip
//

import Domain

/// 프리뷰용 `TripRepository`. 구현 타깃은 DomainTesting 에 의존할 수 없어 여기 둔다.
///
/// 지역 하나를 주고, 나머지는 모두 실패한다. 프리뷰는 처음 모습만 확인한다.
struct PreviewTripRepository: TripRepository {
    func fetchMyTrips() async throws(TripError) -> [TripSummary] {
        throw .unavailable
    }

    func fetchTrip(id _: TripID) async throws(TripError) -> TripDetail {
        throw .unavailable
    }

    func createTrip(_: TripDraft) async throws(TripError) -> TripDetail {
        throw .unavailable
    }

    func updateTrip(id _: TripID, _: TripRevision) async throws(TripError) -> TripDetail {
        throw .unavailable
    }

    func deleteTrip(id _: TripID) async throws(TripError) {
        throw .unavailable
    }

    func leaveTrip(id _: TripID) async throws(TripError) {
        throw .unavailable
    }

    func fetchRegions() async throws(TripError) -> [RegionGroup] {
        [RegionGroup(name: PreviewRegion.groupName, regions: [
            Region(code: PreviewRegion.code, name: PreviewRegion.name, fullName: PreviewRegion.fullName),
        ])]
    }

    func tripChanges() async -> AsyncStream<TripChange> {
        AsyncStream { $0.finish() }
    }
}

private enum PreviewRegion {
    static let groupName = "강원"
    static let code = "51150"
    static let name = "강릉"
    static let fullName = "강원 강릉"
}
