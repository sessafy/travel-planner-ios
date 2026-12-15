//
//  ScheduleRepository.swift
//  Domain
//

/// 일정과 확정 저장소.
///
/// Domain 은 프로토콜만 선언한다. 구현은 Data 의 `RemoteTripRepository` 가 `TripRepository` 와 함께 채택한다
/// (같은 인스턴스라 변경 알림이 `TripRepository.tripChanges()` 로 간다).
/// 테스트·데모용 스텁은 DomainTesting 의 `StubScheduleRepository` 다.
public protocol ScheduleRepository: Sendable {
    /// DAY 1 부터 마지막 날까지, 빈 날도 포함한다.
    func fetchSchedule(tripID: TripID) async throws(TripError) -> TripSchedule
    /// 고른 후보를 그날 맨 뒤에 순서대로 붙인다. 바뀐 그날을 돌려준다. 성공하면 `.scheduleChanged` 가 온다.
    func addScheduleItems(tripID: TripID, day: Int, candidateIDs: [PlaceCandidateID]) async throws(TripError) -> ScheduleDay
    /// 그날 항목 전체를 새 순서로 보낸다. 바뀐 그날을 돌려준다. 성공하면 `.scheduleChanged` 가 온다.
    func reorderScheduleItems(tripID: TripID, day: Int, itemIDs: [ScheduleItemID]) async throws(TripError) -> ScheduleDay
    /// 일정에서 뺀다(후보는 남는다). 성공하면 `.scheduleChanged` 가 온다.
    func removeScheduleItem(tripID: TripID, itemID: ScheduleItemID) async throws(TripError)
    /// 일정을 확정한다(계획자만). 성공하면 `.updated` 가 온다.
    func confirmTrip(tripID: TripID) async throws(TripError) -> TripDetail
    /// 확정을 취소하고 의견 받는 중으로 돌린다(계획자만). 성공하면 `.updated` 가 온다.
    func cancelConfirmation(tripID: TripID) async throws(TripError) -> TripDetail
}
