//
//  TripRepository.swift
//  Domain
//

/// 여행 저장소.
///
/// Domain 은 프로토콜만 선언한다. 구현은 Data 의 `RemoteTripRepository`,
/// 테스트·데모용 스텁은 DomainTesting 의 `StubTripRepository` 다.
public protocol TripRepository: Sendable {
    /// 내 여행 목록. 끝나지 않은 여행이 출발일 빠른 순으로 먼저, 끝난 여행이 맨 뒤다.
    func fetchMyTrips() async throws(TripError) -> [TripSummary]
    /// 여행 하나.
    func fetchTrip(id: TripID) async throws(TripError) -> TripDetail
    /// 여행을 만든다. 성공하면 `tripChanges()` 에 `.created` 가 온다.
    func createTrip(_ draft: TripDraft) async throws(TripError) -> TripDetail
    /// 이름과 기간을 바꾼다. 성공하면 `tripChanges()` 에 `.updated` 가 온다.
    func updateTrip(id: TripID, _ revision: TripRevision) async throws(TripError) -> TripDetail
    /// 여행을 지운다(계획자만). 성공하면 `tripChanges()` 에 `.deleted` 가 온다. 이미 없는 여행이면 성공으로 본다.
    func deleteTrip(id: TripID) async throws(TripError)
    /// 여행에서 나간다(동행자만). 성공하면 `tripChanges()` 에 `.left` 가 온다. 이미 나갔거나 없는 여행이면 성공으로 본다.
    func leaveTrip(id: TripID) async throws(TripError)
    /// 여행 만들기의 지역 선택지.
    func fetchRegions() async throws(TripError) -> [RegionGroup]
    /// 만들기·수정·삭제·나가기가 성공할 때마다 값이 온다. 구독마다 따로 스트림을 만든다.
    /// 첫 값은 없다. 구독을 끝내려면 순회하는 Task 를 취소한다.
    func tripChanges() async -> AsyncStream<TripChange>
}
