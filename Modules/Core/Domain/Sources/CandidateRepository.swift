//
//  CandidateRepository.swift
//  Domain
//

/// 장소 후보·반응 저장소.
///
/// Domain 은 프로토콜만 선언한다. 구현은 Data 의 `RemoteTripRepository` 가 `TripRepository` 와 함께 채택한다
/// (같은 인스턴스라 변경 알림이 `TripRepository.tripChanges()` 로 간다).
/// 테스트·데모용 스텁은 DomainTesting 의 `StubCandidateRepository` 다.
public protocol CandidateRepository: Sendable {
    /// 여행의 장소 후보 목록.
    func fetchCandidates(tripID: TripID, sort: CandidateSort) async throws(TripError) -> PlaceCandidateList
    /// 후보를 더한다. 성공하면 `TripRepository.tripChanges()` 에 `.candidatesChanged` 가 온다. 같은 이름도 막지 않는다.
    func addCandidate(tripID: TripID, _ draft: PlaceCandidateDraft) async throws(TripError) -> PlaceCandidate
    /// 후보의 장소명·주소·메모를 바꾼다(계획자만). 바뀐 후보를 돌려준다. 성공하면 `.candidatesChanged` 가 온다.
    func updateCandidate(
        tripID: TripID,
        candidateID: PlaceCandidateID,
        _ draft: PlaceCandidateDraft
    ) async throws(TripError) -> PlaceCandidate
    /// 후보를 지운다(계획자만). 이미 지워진 후보도 성공으로 본다. 성공하면 `.candidatesChanged` 가 온다.
    func deleteCandidate(tripID: TripID, candidateID: PlaceCandidateID) async throws(TripError)
    /// `reaction` 이 nil 이면 내 반응을 지운다. 바뀐 후보를 돌려준다. 성공하면 `.candidatesChanged` 가 온다.
    func setReaction(
        tripID: TripID,
        candidateID: PlaceCandidateID,
        _ reaction: PlaceReaction?
    ) async throws(TripError) -> PlaceCandidate
    /// 여행의 반응 현황.
    func fetchReactionStatus(tripID: TripID) async throws(TripError) -> ReactionStatus
}
