//
//  StubScheduleRepository.swift
//  DomainTesting
//

import Domain

/// 정해진 결과를 돌려주고 호출을 기록하는 `ScheduleRepository`.
///
/// 테스트와 데모 앱이 함께 쓴다. `StubCandidateRepository` 와 모양을 맞췄다.
/// 변경 알림(`.scheduleChanged`·`.updated`)은 `TripRepository.tripChanges()` 쪽이라 여기서는 보내지 않는다.
/// 알림이 필요한 테스트는 `StubTripRepository.send(_:)` 로 흘린다.
/// 테스트는 `waitForCalls(count:)` 로 호출이 쌓이기를 기다리고(`sleep` 대신),
/// `holdNextWrite()`·`releaseHeldWrites()` 로 쓰기(일정 추가·순서 바꾸기·빼기·확정·확정 취소) 하나를,
/// `holdNextFetch()`·`releaseHeldFetches()` 로 일정 읽기 하나를 붙잡아 진행 중 상태를 재현한다.
public actor StubScheduleRepository: ScheduleRepository {
    /// 기록한 호출.
    public enum Call: Equatable, Sendable {
        case fetchSchedule(TripID)
        case addScheduleItems(TripID, day: Int, [PlaceCandidateID])
        case reorderScheduleItems(TripID, day: Int, [ScheduleItemID])
        case removeScheduleItem(TripID, ScheduleItemID)
        case confirmTrip(TripID)
        case cancelConfirmation(TripID)
    }

    public private(set) var calls: [Call] = []

    private var fetchScheduleResult: Result<TripSchedule, TripError>
    private var addScheduleItemsResult: Result<ScheduleDay, TripError>
    private var reorderScheduleItemsResult: Result<ScheduleDay, TripError>
    private var removeScheduleItemResult: Result<Void, TripError>
    private var confirmTripResult: Result<TripDetail, TripError>
    private var cancelConfirmationResult: Result<TripDetail, TripError>

    private var callWaiters: [(count: Int, continuation: CheckedContinuation<Void, Never>)] = []
    private var holdsNextWrite = false
    private var heldWrites: [CheckedContinuation<Void, Never>] = []
    private var holdsNextFetch = false
    private var heldFetches: [CheckedContinuation<Void, Never>] = []

    public init(
        fetchScheduleResult: Result<TripSchedule, TripError> = .success(.fixture()),
        addScheduleItemsResult: Result<ScheduleDay, TripError> = .success(
            ScheduleDay(day: 1, date: TripFixtureValue.gangneungStart, items: [.fixture()])
        ),
        reorderScheduleItemsResult: Result<ScheduleDay, TripError> = .success(
            ScheduleDay(day: 1, date: TripFixtureValue.gangneungStart, items: [.fixture()])
        ),
        removeScheduleItemResult: Result<Void, TripError> = .success(()),
        confirmTripResult: Result<TripDetail, TripError> = .success(.fixture(phase: .confirmed)),
        cancelConfirmationResult: Result<TripDetail, TripError> = .success(.fixture())
    ) {
        self.fetchScheduleResult = fetchScheduleResult
        self.addScheduleItemsResult = addScheduleItemsResult
        self.reorderScheduleItemsResult = reorderScheduleItemsResult
        self.removeScheduleItemResult = removeScheduleItemResult
        self.confirmTripResult = confirmTripResult
        self.cancelConfirmationResult = cancelConfirmationResult
    }

    // MARK: 결과 바꾸기

    public func setFetchScheduleResult(_ result: Result<TripSchedule, TripError>) {
        fetchScheduleResult = result
    }

    public func setAddScheduleItemsResult(_ result: Result<ScheduleDay, TripError>) {
        addScheduleItemsResult = result
    }

    public func setReorderScheduleItemsResult(_ result: Result<ScheduleDay, TripError>) {
        reorderScheduleItemsResult = result
    }

    public func setRemoveScheduleItemResult(_ result: Result<Void, TripError>) {
        removeScheduleItemResult = result
    }

    public func setConfirmTripResult(_ result: Result<TripDetail, TripError>) {
        confirmTripResult = result
    }

    public func setCancelConfirmationResult(_ result: Result<TripDetail, TripError>) {
        cancelConfirmationResult = result
    }

    // MARK: 테스트 동기화

    /// 기록한 호출이 `count` 개 이상이 될 때까지 기다린다.
    public func waitForCalls(count: Int) async {
        guard calls.count < count else { return }
        await withCheckedContinuation { continuation in
            callWaiters.append((count, continuation))
        }
    }

    /// 다음 쓰기(일정 추가·순서 바꾸기·빼기·확정·확정 취소) 하나를 호출만 기록하고 붙잡아 둔다. 결과는 놓을 때의 값으로 정한다.
    public func holdNextWrite() {
        holdsNextWrite = true
    }

    /// 붙잡아 둔 쓰기를 놓는다.
    public func releaseHeldWrites() {
        let held = heldWrites
        heldWrites = []
        for continuation in held {
            continuation.resume()
        }
    }

    /// 다음 일정 읽기 하나를 호출만 기록하고 붙잡아 둔다. 결과는 놓을 때의 값으로 정한다.
    public func holdNextFetch() {
        holdsNextFetch = true
    }

    /// 붙잡아 둔 일정 읽기를 놓는다.
    public func releaseHeldFetches() {
        let held = heldFetches
        heldFetches = []
        for continuation in held {
            continuation.resume()
        }
    }

    // MARK: ScheduleRepository

    public func fetchSchedule(tripID: TripID) async throws(TripError) -> TripSchedule {
        record(.fetchSchedule(tripID))
        if holdsNextFetch {
            holdsNextFetch = false
            await withCheckedContinuation { continuation in
                heldFetches.append(continuation)
            }
        }
        return try fetchScheduleResult.get()
    }

    public func addScheduleItems(
        tripID: TripID,
        day: Int,
        candidateIDs: [PlaceCandidateID]
    ) async throws(TripError) -> ScheduleDay {
        record(.addScheduleItems(tripID, day: day, candidateIDs))
        await waitIfHeld()
        return try addScheduleItemsResult.get()
    }

    public func reorderScheduleItems(
        tripID: TripID,
        day: Int,
        itemIDs: [ScheduleItemID]
    ) async throws(TripError) -> ScheduleDay {
        record(.reorderScheduleItems(tripID, day: day, itemIDs))
        await waitIfHeld()
        return try reorderScheduleItemsResult.get()
    }

    public func removeScheduleItem(tripID: TripID, itemID: ScheduleItemID) async throws(TripError) {
        record(.removeScheduleItem(tripID, itemID))
        await waitIfHeld()
        try removeScheduleItemResult.get()
    }

    public func confirmTrip(tripID: TripID) async throws(TripError) -> TripDetail {
        record(.confirmTrip(tripID))
        await waitIfHeld()
        return try confirmTripResult.get()
    }

    public func cancelConfirmation(tripID: TripID) async throws(TripError) -> TripDetail {
        record(.cancelConfirmation(tripID))
        await waitIfHeld()
        return try cancelConfirmationResult.get()
    }

    private func waitIfHeld() async {
        guard holdsNextWrite else { return }
        holdsNextWrite = false
        await withCheckedContinuation { continuation in
            heldWrites.append(continuation)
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
