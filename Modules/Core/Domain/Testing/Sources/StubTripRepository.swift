//
//  StubTripRepository.swift
//  DomainTesting
//

import Domain

/// 정해진 결과를 돌려주고 호출을 기록하는 `TripRepository`.
///
/// 테스트와 데모 앱이 함께 쓴다. 모듈마다 스텁을 새로 만들지 않는다.
/// 변경 메서드가 성공하면 Remote 구현처럼 `tripChanges()` 구독자에게 변경을 보낸다.
/// 테스트는 `send(_:)` 로 변경을 직접 흘릴 수 있고, `waitForCalls(count:)`·`waitForSubscribers(count:)` 로
/// 호출·구독이 쌓이기를 기다린다(`sleep` 대신). 읽기가 겹치는 순서를 재현할 때는 `holdNextRead()` 로 다음 읽기
/// 하나를 붙잡아 두고 `releaseHeldReads()` 로 놓는다.
public actor StubTripRepository: TripRepository {
    /// 기록한 호출.
    public enum Call: Equatable, Sendable {
        case fetchMyTrips
        case fetchTrip(TripID)
        case createTrip(TripDraft)
        case updateTrip(TripID, TripRevision)
        case deleteTrip(TripID)
        case leaveTrip(TripID)
        case fetchRegions
    }

    public private(set) var calls: [Call] = []

    private var fetchMyTripsResult: Result<[TripSummary], TripError>
    private var fetchTripResult: Result<TripDetail, TripError>
    private var createTripResult: Result<TripDetail, TripError>
    private var updateTripResult: Result<TripDetail, TripError>
    private var deleteTripResult: Result<Void, TripError>
    private var leaveTripResult: Result<Void, TripError>
    private var fetchRegionsResult: Result<[RegionGroup], TripError>

    private var subscribers: [Int: AsyncStream<TripChange>.Continuation] = [:]
    private var nextSubscriberID = 0
    private var callWaiters: [(count: Int, continuation: CheckedContinuation<Void, Never>)] = []
    private var subscriberWaiters: [(count: Int, continuation: CheckedContinuation<Void, Never>)] = []
    private var holdsNextRead = false
    private var heldReads: [CheckedContinuation<Void, Never>] = []

    public init(
        fetchMyTripsResult: Result<[TripSummary], TripError> = .success(TripSummary.fixtures),
        fetchTripResult: Result<TripDetail, TripError> = .success(.fixture()),
        createTripResult: Result<TripDetail, TripError> = .success(.fixture()),
        updateTripResult: Result<TripDetail, TripError> = .success(.fixture()),
        deleteTripResult: Result<Void, TripError> = .success(()),
        leaveTripResult: Result<Void, TripError> = .success(()),
        fetchRegionsResult: Result<[RegionGroup], TripError> = .success(RegionGroup.fixtures)
    ) {
        self.fetchMyTripsResult = fetchMyTripsResult
        self.fetchTripResult = fetchTripResult
        self.createTripResult = createTripResult
        self.updateTripResult = updateTripResult
        self.deleteTripResult = deleteTripResult
        self.leaveTripResult = leaveTripResult
        self.fetchRegionsResult = fetchRegionsResult
    }

    // MARK: 결과 바꾸기

    public func setFetchMyTripsResult(_ result: Result<[TripSummary], TripError>) {
        fetchMyTripsResult = result
    }

    public func setFetchTripResult(_ result: Result<TripDetail, TripError>) {
        fetchTripResult = result
    }

    public func setCreateTripResult(_ result: Result<TripDetail, TripError>) {
        createTripResult = result
    }

    public func setUpdateTripResult(_ result: Result<TripDetail, TripError>) {
        updateTripResult = result
    }

    public func setDeleteTripResult(_ result: Result<Void, TripError>) {
        deleteTripResult = result
    }

    public func setLeaveTripResult(_ result: Result<Void, TripError>) {
        leaveTripResult = result
    }

    public func setFetchRegionsResult(_ result: Result<[RegionGroup], TripError>) {
        fetchRegionsResult = result
    }

    // MARK: 테스트 동기화

    /// 구독자 모두에게 변경을 보낸다.
    public func send(_ change: TripChange) {
        for continuation in subscribers.values {
            continuation.yield(change)
        }
    }

    /// 변경 스트림을 모두 끝낸다. 구독하던 쪽이 이미 보낸 변경을 다 처리하고 돌아오기를 기다릴 때 쓴다.
    public func finishChanges() {
        for continuation in subscribers.values {
            continuation.finish()
        }
    }

    /// 다음 `fetchMyTrips()`·`fetchTrip(id:)` 하나를 호출만 기록하고 붙잡아 둔다. 그 뒤의 읽기는 붙잡지 않는다.
    /// 붙잡은 읽기의 결과는 놓을 때의 값으로 정한다.
    public func holdNextRead() {
        holdsNextRead = true
    }

    /// 붙잡아 둔 읽기를 놓는다.
    public func releaseHeldReads() {
        let held = heldReads
        heldReads = []
        for continuation in held {
            continuation.resume()
        }
    }

    /// 기록한 호출이 `count` 개 이상이 될 때까지 기다린다.
    public func waitForCalls(count: Int) async {
        guard calls.count < count else { return }
        await withCheckedContinuation { continuation in
            callWaiters.append((count, continuation))
        }
    }

    /// `tripChanges()` 구독이 `count` 개 이상이 될 때까지 기다린다. 변경을 보내기 전에 구독이 걸렸는지 맞출 때 쓴다.
    public func waitForSubscribers(count: Int) async {
        guard subscribers.count < count else { return }
        await withCheckedContinuation { continuation in
            subscriberWaiters.append((count, continuation))
        }
    }

    // MARK: TripRepository

    public func fetchMyTrips() async throws(TripError) -> [TripSummary] {
        record(.fetchMyTrips)
        await waitIfHeld()
        return try fetchMyTripsResult.get()
    }

    public func fetchTrip(id: TripID) async throws(TripError) -> TripDetail {
        record(.fetchTrip(id))
        await waitIfHeld()
        return try fetchTripResult.get()
    }

    public func createTrip(_ draft: TripDraft) async throws(TripError) -> TripDetail {
        record(.createTrip(draft))
        let detail = try createTripResult.get()
        send(.created(detail.id))
        return detail
    }

    public func updateTrip(id: TripID, _ revision: TripRevision) async throws(TripError) -> TripDetail {
        record(.updateTrip(id, revision))
        let detail = try updateTripResult.get()
        send(.updated(id))
        return detail
    }

    public func deleteTrip(id: TripID) async throws(TripError) {
        record(.deleteTrip(id))
        try deleteTripResult.get()
        send(.deleted(id))
    }

    public func leaveTrip(id: TripID) async throws(TripError) {
        record(.leaveTrip(id))
        try leaveTripResult.get()
        send(.left(id))
    }

    public func fetchRegions() async throws(TripError) -> [RegionGroup] {
        record(.fetchRegions)
        return try fetchRegionsResult.get()
    }

    public func tripChanges() async -> AsyncStream<TripChange> {
        let id = nextSubscriberID
        nextSubscriberID += 1
        let (stream, continuation) = AsyncStream<TripChange>.makeStream()
        subscribers[id] = continuation
        continuation.onTermination = { [weak self] _ in
            guard let self else {
                return
            }
            Task { await self.removeSubscriber(id) }
        }
        let ready = subscriberWaiters.filter { subscribers.count >= $0.count }
        subscriberWaiters.removeAll { subscribers.count >= $0.count }
        for waiter in ready {
            waiter.continuation.resume()
        }
        return stream
    }

    private func removeSubscriber(_ id: Int) {
        subscribers[id] = nil
    }

    private func waitIfHeld() async {
        guard holdsNextRead else { return }
        holdsNextRead = false
        await withCheckedContinuation { continuation in
            heldReads.append(continuation)
        }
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
