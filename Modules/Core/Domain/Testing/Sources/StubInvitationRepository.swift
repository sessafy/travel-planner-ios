//
//  StubInvitationRepository.swift
//  DomainTesting
//

import Domain

/// 정해진 결과를 돌려주고 호출을 기록하는 `InvitationRepository`.
///
/// 테스트와 데모 앱이 함께 쓴다. `StubTripRepository` 와 모양을 맞췄다.
/// 참여 알림(`.joined`)은 `TripRepository.tripChanges()` 쪽이라 여기서는 보내지 않는다.
/// 테스트는 `waitForCalls(count:)` 로 호출이 쌓이기를 기다리고(`sleep` 대신),
/// `holdNextJoin()`·`releaseHeldJoins()` 로 참여 하나를, `holdNextPreview()`·`releaseHeldPreviews()` 로 미리보기 하나를
/// 붙잡아 진행 중 상태와 겹친 요청의 순서를 재현한다.
public actor StubInvitationRepository: InvitationRepository {
    public private(set) var previewedCodes: [String] = []
    public private(set) var joinedCodes: [String] = []

    private var previewResult: Result<InvitationPreview, InvitationError>
    private var joinResult: Result<TripDetail, InvitationError>

    private var callWaiters: [(count: Int, continuation: CheckedContinuation<Void, Never>)] = []
    private var holdsNextJoin = false
    private var heldJoins: [CheckedContinuation<Void, Never>] = []
    private var holdsNextPreview = false
    private var heldPreviews: [CheckedContinuation<Void, Never>] = []

    public init(
        previewResult: Result<InvitationPreview, InvitationError> = .success(.fixture()),
        joinResult: Result<TripDetail, InvitationError> = .success(.fixture(myRole: .companion))
    ) {
        self.previewResult = previewResult
        self.joinResult = joinResult
    }

    /// 미리보기·참여 호출 수의 합.
    public var callCount: Int {
        previewedCodes.count + joinedCodes.count
    }

    // MARK: 결과 바꾸기

    public func setPreviewResult(_ result: Result<InvitationPreview, InvitationError>) {
        previewResult = result
    }

    public func setJoinResult(_ result: Result<TripDetail, InvitationError>) {
        joinResult = result
    }

    // MARK: 테스트 동기화

    /// 미리보기·참여 호출 수의 합이 `count` 이상이 될 때까지 기다린다.
    public func waitForCalls(count: Int) async {
        guard callCount < count else { return }
        await withCheckedContinuation { continuation in
            callWaiters.append((count, continuation))
        }
    }

    /// 다음 `joinTrip(code:)` 하나를 호출만 기록하고 붙잡아 둔다. 결과는 놓을 때의 값으로 정한다.
    public func holdNextJoin() {
        holdsNextJoin = true
    }

    /// 붙잡아 둔 참여를 놓는다.
    public func releaseHeldJoins() {
        let held = heldJoins
        heldJoins = []
        for continuation in held {
            continuation.resume()
        }
    }

    /// 다음 `previewInvitation(code:)` 하나를 호출만 기록하고 붙잡아 둔다. 결과는 놓을 때의 값으로 정한다.
    public func holdNextPreview() {
        holdsNextPreview = true
    }

    /// 붙잡아 둔 미리보기를 놓는다.
    public func releaseHeldPreviews() {
        let held = heldPreviews
        heldPreviews = []
        for continuation in held {
            continuation.resume()
        }
    }

    // MARK: InvitationRepository

    public func previewInvitation(code: String) async throws(InvitationError) -> InvitationPreview {
        previewedCodes.append(code)
        notifyWaiters()
        if holdsNextPreview {
            holdsNextPreview = false
            await withCheckedContinuation { continuation in
                heldPreviews.append(continuation)
            }
        }
        return try previewResult.get()
    }

    public func joinTrip(code: String) async throws(InvitationError) -> TripDetail {
        joinedCodes.append(code)
        notifyWaiters()
        if holdsNextJoin {
            holdsNextJoin = false
            await withCheckedContinuation { continuation in
                heldJoins.append(continuation)
            }
        }
        return try joinResult.get()
    }

    private func notifyWaiters() {
        let ready = callWaiters.filter { callCount >= $0.count }
        callWaiters.removeAll { callCount >= $0.count }
        for waiter in ready {
            waiter.continuation.resume()
        }
    }
}
