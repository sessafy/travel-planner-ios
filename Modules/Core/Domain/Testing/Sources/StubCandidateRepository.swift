//
//  StubCandidateRepository.swift
//  DomainTesting
//

import Domain

/// 정해진 결과를 돌려주고 호출을 기록하는 `CandidateRepository`.
///
/// 테스트와 데모 앱이 함께 쓴다. `StubTripRepository` 와 모양을 맞췄다.
/// 변경 알림(`.candidatesChanged`·`.reactionChanged`)은 `TripRepository.tripChanges()` 쪽이라 여기서는 보내지 않는다.
/// 알림이 필요한 테스트는 `StubTripRepository.send(_:)` 로 흘린다.
/// 테스트는 `waitForCalls(count:)` 로 호출이 쌓이기를 기다리고(`sleep` 대신),
/// `holdNextReaction()`·`releaseHeldReactions()` 로 반응 저장 하나를, `holdNextAdd()`·`releaseHeldAdds()` 로
/// 후보 추가 하나를, `holdNextFetch()`·`releaseHeldFetches()` 로 목록 읽기 하나를 붙잡아 진행 중 상태를 재현한다.
public actor StubCandidateRepository: CandidateRepository {
    /// 기록한 호출.
    public enum Call: Equatable, Sendable {
        case fetchCandidates(TripID, CandidateSort)
        case addCandidate(TripID, PlaceCandidateDraft)
        case updateCandidate(TripID, PlaceCandidateID, PlaceCandidateDraft)
        case deleteCandidate(TripID, PlaceCandidateID)
        case setReaction(TripID, PlaceCandidateID, PlaceReaction?)
        case fetchReactionStatus(TripID)
    }

    public private(set) var calls: [Call] = []

    private var fetchCandidatesResult: Result<PlaceCandidateList, TripError>
    private var addCandidateResult: Result<PlaceCandidate, TripError>
    private var updateCandidateResult: Result<PlaceCandidate, TripError>
    private var deleteCandidateResult: Result<Void, TripError>
    private var setReactionResult: Result<PlaceCandidate, TripError>
    private var fetchReactionStatusResult: Result<ReactionStatus, TripError>

    private var callWaiters: [(count: Int, continuation: CheckedContinuation<Void, Never>)] = []
    private var holdsNextReaction = false
    private var heldReactions: [CheckedContinuation<Void, Never>] = []
    private var holdsNextAdd = false
    private var heldAdds: [CheckedContinuation<Void, Never>] = []
    private var holdsNextFetch = false
    private var heldFetches: [CheckedContinuation<Void, Never>] = []

    public init(
        fetchCandidatesResult: Result<PlaceCandidateList, TripError> = .success(.fixture()),
        addCandidateResult: Result<PlaceCandidate, TripError> = .success(.fixture()),
        updateCandidateResult: Result<PlaceCandidate, TripError> = .success(.fixture()),
        deleteCandidateResult: Result<Void, TripError> = .success(()),
        setReactionResult: Result<PlaceCandidate, TripError> = .success(.fixture()),
        fetchReactionStatusResult: Result<ReactionStatus, TripError> = .success(.fixture())
    ) {
        self.fetchCandidatesResult = fetchCandidatesResult
        self.addCandidateResult = addCandidateResult
        self.updateCandidateResult = updateCandidateResult
        self.deleteCandidateResult = deleteCandidateResult
        self.setReactionResult = setReactionResult
        self.fetchReactionStatusResult = fetchReactionStatusResult
    }

    // MARK: 결과 바꾸기

    public func setFetchCandidatesResult(_ result: Result<PlaceCandidateList, TripError>) {
        fetchCandidatesResult = result
    }

    public func setAddCandidateResult(_ result: Result<PlaceCandidate, TripError>) {
        addCandidateResult = result
    }

    public func setUpdateCandidateResult(_ result: Result<PlaceCandidate, TripError>) {
        updateCandidateResult = result
    }

    public func setDeleteCandidateResult(_ result: Result<Void, TripError>) {
        deleteCandidateResult = result
    }

    public func setSetReactionResult(_ result: Result<PlaceCandidate, TripError>) {
        setReactionResult = result
    }

    public func setFetchReactionStatusResult(_ result: Result<ReactionStatus, TripError>) {
        fetchReactionStatusResult = result
    }

    // MARK: 테스트 동기화

    /// 기록한 호출이 `count` 개 이상이 될 때까지 기다린다.
    public func waitForCalls(count: Int) async {
        guard calls.count < count else { return }
        await withCheckedContinuation { continuation in
            callWaiters.append((count, continuation))
        }
    }

    /// 다음 `setReaction` 하나를 호출만 기록하고 붙잡아 둔다. 결과는 놓을 때의 값으로 정한다.
    public func holdNextReaction() {
        holdsNextReaction = true
    }

    /// 붙잡아 둔 반응 저장을 놓는다.
    public func releaseHeldReactions() {
        let held = heldReactions
        heldReactions = []
        for continuation in held {
            continuation.resume()
        }
    }

    /// 다음 `addCandidate` 하나를 호출만 기록하고 붙잡아 둔다. 결과는 놓을 때의 값으로 정한다.
    public func holdNextAdd() {
        holdsNextAdd = true
    }

    /// 붙잡아 둔 후보 추가를 놓는다.
    public func releaseHeldAdds() {
        let held = heldAdds
        heldAdds = []
        for continuation in held {
            continuation.resume()
        }
    }

    /// 다음 `fetchCandidates` 하나를 호출만 기록하고 붙잡아 둔다. 결과는 놓을 때의 값으로 정한다.
    public func holdNextFetch() {
        holdsNextFetch = true
    }

    /// 붙잡아 둔 목록 읽기를 놓는다.
    public func releaseHeldFetches() {
        let held = heldFetches
        heldFetches = []
        for continuation in held {
            continuation.resume()
        }
    }

    // MARK: CandidateRepository

    public func fetchCandidates(tripID: TripID, sort: CandidateSort) async throws(TripError) -> PlaceCandidateList {
        record(.fetchCandidates(tripID, sort))
        if holdsNextFetch {
            holdsNextFetch = false
            await withCheckedContinuation { continuation in
                heldFetches.append(continuation)
            }
        }
        return try fetchCandidatesResult.get()
    }

    public func addCandidate(tripID: TripID, _ draft: PlaceCandidateDraft) async throws(TripError) -> PlaceCandidate {
        record(.addCandidate(tripID, draft))
        if holdsNextAdd {
            holdsNextAdd = false
            await withCheckedContinuation { continuation in
                heldAdds.append(continuation)
            }
        }
        return try addCandidateResult.get()
    }

    public func updateCandidate(
        tripID: TripID,
        candidateID: PlaceCandidateID,
        _ draft: PlaceCandidateDraft
    ) async throws(TripError) -> PlaceCandidate {
        record(.updateCandidate(tripID, candidateID, draft))
        return try updateCandidateResult.get()
    }

    public func deleteCandidate(tripID: TripID, candidateID: PlaceCandidateID) async throws(TripError) {
        record(.deleteCandidate(tripID, candidateID))
        try deleteCandidateResult.get()
    }

    public func setReaction(
        tripID: TripID,
        candidateID: PlaceCandidateID,
        _ reaction: PlaceReaction?
    ) async throws(TripError) -> PlaceCandidate {
        record(.setReaction(tripID, candidateID, reaction))
        if holdsNextReaction {
            holdsNextReaction = false
            await withCheckedContinuation { continuation in
                heldReactions.append(continuation)
            }
        }
        return try setReactionResult.get()
    }

    public func fetchReactionStatus(tripID: TripID) async throws(TripError) -> ReactionStatus {
        record(.fetchReactionStatus(tripID))
        return try fetchReactionStatusResult.get()
    }

    private func record(_ call: Call) {
        calls.append(call)
        let ready = callWaiters.filter { calls.count >= $0.count }
        callWaiters.removeAll { calls.count >= $0.count }
        for waiter in ready {
            waiter.continuation.resume()
        }
    }
}
