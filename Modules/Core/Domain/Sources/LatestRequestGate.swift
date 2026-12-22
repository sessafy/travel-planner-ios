//
//  LatestRequestGate.swift
//  Domain
//

/// 겹쳐 시작한 같은 종류의 읽기 중 가장 최근 요청의 결과만 반영하게 돕는다.
///
/// 홈·상세 ViewModel 이 새로고침과 변경 알림 재조회가 겹칠 때 쓴다(결정 T2).
/// - `begin(alertsFailure:)` 로 번호를 받고, 결과를 받은 뒤 `isLatest(_:)` 로 반영할지 정한다.
/// - 밀린 요청은 `waitForLatest()` 로 최신 요청이 끝날 때까지 기다린다(당겨서 새로고침 표시를 결과까지 유지).
/// - 최신 요청은 결과를 반영한 뒤 `finish(_:)` 를 부른다. 취소·실패 경로도 빠짐없이 불러야 기다리던 요청이 풀린다.
/// - 겹친 요청 중 하나라도 실패를 알려야 했으면 최신 요청이 `consumeAlertsFailure()` 로 그 값을 이어받는다.
///
/// UI 를 import 하지 않는 동시성 도구라 두 기능 모듈이 함께 의존하는 Domain 에 둔다.
@MainActor
public final class LatestRequestGate {
    public init() {}

    private var latest = 0
    private var finished = 0
    private var pendingAlertsFailure = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    /// 읽기를 시작하고 요청 번호를 받는다.
    /// - Parameter alertsFailure: 이 읽기가 실패하면 사용자에게 알려야 하는지. 겹친 요청끼리 OR 로 쌓인다.
    public func begin(alertsFailure: Bool = false) -> Int {
        latest += 1
        pendingAlertsFailure = pendingAlertsFailure || alertsFailure
        return latest
    }

    /// 이 요청보다 나중에 시작한 요청이 없는지.
    public func isLatest(_ request: Int) -> Bool {
        request == latest
    }

    /// 쌓인 실패 알림 여부를 꺼내고 비운다. 최신 요청이 결과를 반영할 때 한 번 부른다.
    public func consumeAlertsFailure() -> Bool {
        defer { pendingAlertsFailure = false }
        return pendingAlertsFailure
    }

    /// 최신 요청이 끝날 때까지 기다린다. 이미 끝났으면 바로 돌아온다.
    public func waitForLatest() async {
        guard finished < latest else { return }
        await withCheckedContinuation { continuation in
            waiters.append(continuation)
        }
    }

    /// 요청이 끝났다. 최신 요청이면 기다리던 밀린 요청을 놓는다.
    ///
    /// 밀린 요청이 늦게 끝나도 기록을 되돌리지 않는다. 되돌리면 이미 끝난 최신 요청을 끝없이 기다리게 된다.
    public func finish(_ request: Int) {
        finished = max(finished, request)
        guard finished == latest else { return }
        let released = waiters
        waiters = []
        for waiter in released {
            waiter.resume()
        }
    }
}
