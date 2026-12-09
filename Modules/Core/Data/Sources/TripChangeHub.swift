//
//  TripChangeHub.swift
//  Data
//

import Domain

/// 여행 변경을 구독자 모두에게 나눠 보낸다. `RemoteTripRepository.tripChanges()` 가 쓴다.
///
/// 구독자 관리는 `AuthSession.states()` 와 같다. 다만 초기값이 없다. 변경은 일어난 사실이라
/// 구독하기 전의 변경은 다시 보내지 않는다(구독하는 화면은 처음에 직접 읽는다).
actor TripChangeHub {
    private var subscribers: [Int: AsyncStream<TripChange>.Continuation] = [:]
    private var nextSubscriberID = 0

    /// 구독마다 따로 스트림을 만든다. 구독을 끝내려면 순회하는 Task 를 취소한다.
    func changes() -> AsyncStream<TripChange> {
        let (stream, continuation) = AsyncStream<TripChange>.makeStream()
        let id = nextSubscriberID
        nextSubscriberID += 1
        subscribers[id] = continuation
        continuation.onTermination = { [weak self] _ in
            guard let self else {
                return
            }
            Task { await self.removeSubscriber(id) }
        }
        return stream
    }

    func send(_ change: TripChange) {
        for continuation in subscribers.values {
            continuation.yield(change)
        }
    }

    private func removeSubscriber(_ id: Int) {
        subscribers[id] = nil
    }
}
