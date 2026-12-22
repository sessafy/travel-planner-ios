//
//  PreviewTripRepository.swift
//  Trip
//

import Domain

/// 프리뷰용 `TripRepository`·`CandidateRepository`·`ScheduleRepository`. 구현 타깃은 DomainTesting 에 의존할 수 없어 여기 둔다.
///
/// 지역 하나를 주고, 나머지는 모두 실패한다. 프리뷰는 처음 모습만 확인한다.
struct PreviewTripRepository: TripRepository, CandidateRepository, ScheduleRepository {
    func fetchMyTrips() async throws(TripError) -> [TripSummary] {
        throw .unavailable
    }

    /// 참여하지 않은 여행으로 답한다. 초대 프리뷰가 진입 화면을 보인다.
    func fetchTrip(id _: TripID) async throws(TripError) -> TripDetail {
        throw .notFound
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

    // MARK: CandidateRepository

    func fetchCandidates(tripID _: TripID, sort _: CandidateSort) async throws(TripError) -> PlaceCandidateList {
        throw .unavailable
    }

    func addCandidate(tripID _: TripID, _: PlaceCandidateDraft) async throws(TripError) -> PlaceCandidate {
        throw .unavailable
    }

    func updateCandidate(
        tripID _: TripID,
        candidateID _: PlaceCandidateID,
        _: PlaceCandidateDraft
    ) async throws(TripError) -> PlaceCandidate {
        throw .unavailable
    }

    func deleteCandidate(tripID _: TripID, candidateID _: PlaceCandidateID) async throws(TripError) {
        throw .unavailable
    }

    func setReaction(
        tripID _: TripID,
        candidateID _: PlaceCandidateID,
        _: PlaceReaction?
    ) async throws(TripError) -> PlaceCandidate {
        throw .unavailable
    }

    func fetchReactionStatus(tripID _: TripID) async throws(TripError) -> ReactionStatus {
        throw .unavailable
    }

    // MARK: ScheduleRepository

    func fetchSchedule(tripID _: TripID) async throws(TripError) -> TripSchedule {
        throw .unavailable
    }

    func addScheduleItems(
        tripID _: TripID,
        day _: Int,
        candidateIDs _: [PlaceCandidateID]
    ) async throws(TripError) -> ScheduleDay {
        throw .unavailable
    }

    func reorderScheduleItems(
        tripID _: TripID,
        day _: Int,
        itemIDs _: [ScheduleItemID]
    ) async throws(TripError) -> ScheduleDay {
        throw .unavailable
    }

    func removeScheduleItem(tripID _: TripID, itemID _: ScheduleItemID) async throws(TripError) {
        throw .unavailable
    }

    func confirmTrip(tripID _: TripID) async throws(TripError) -> TripDetail {
        throw .unavailable
    }

    func cancelConfirmation(tripID _: TripID) async throws(TripError) -> TripDetail {
        throw .unavailable
    }
}

private enum PreviewRegion {
    static let groupName = "강원"
    static let code = "51150"
    static let name = "강릉"
    static let fullName = "강원 강릉"
}
