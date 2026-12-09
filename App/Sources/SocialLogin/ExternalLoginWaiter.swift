//
//  ExternalLoginWaiter.swift
//  TravelPlanner
//

import Domain
import UIKit

/// 다른 앱(카카오톡·네이버 앱)으로 나갔다 오는 SDK 로그인의 결과를 한 번만 받는다.
///
/// 앱 로그인은 콜백 URL 이 와야 SDK 가 completion 을 부른다. 사용자가 로그인하지 않고 상태 막대나 앱 전환기로
/// 돌아오면 completion 이 영영 오지 않아 로그인 화면이 잠긴 채로 남는다. 그래서 앱이 백그라운드로 갔다가
/// 다시 활성화된 뒤 `callbackGracePeriod` 안에 **콜백 URL** 이 오지 않으면 `.cancelled` 로 끝낸다.
/// 콜백이 왔으면 SDK 의 토큰 교환(네트워크)이 끝날 때까지 기다린다. 결과 도착 시각으로 판정하면 느린 망에서 성공을 버린다.
///
/// 앱 안에서 뜨는 웹 로그인은 `watchesAppReturn: false` 로 기다린다. 웹 로그인 중 사용자가 다른 앱에 다녀오면
/// 콜백 없이 돌아오는 것이 정상이라 취소 판정을 하지 않고, 결과를 한 번만 쓰는 보호만 받는다.
@MainActor
final class ExternalLoginWaiter {
    /// - Parameter callbackGracePeriod: 다시 활성화된 뒤 콜백 URL 을 기다리는 시간. 콜백은 활성화 직후에 도착한다.
    init(
        notificationCenter: NotificationCenter = .default,
        callbackGracePeriod: Duration = Timing.callbackGracePeriod
    ) {
        self.notificationCenter = notificationCenter
        self.callbackGracePeriod = callbackGracePeriod
    }

    private let notificationCenter: NotificationCenter
    private let callbackGracePeriod: Duration
    /// 지금 기다리는 로그인. 콜백 도착 표시를 남길 곳이다.
    private var current: (any CallbackMarking)?
    /// 시도별로 예약된 취소 판정. 시도가 끝나면 그 시도의 판정만 취소한다. 테스트가 판정이 끝나길 기다리는 데도 쓴다.
    private var cancellationChecks: [ObjectIdentifier: [Task<Void, Never>]] = [:]

    /// `start` 로 SDK 로그인을 시작하고 결과를 기다린다. `start` 가 받은 `finish` 는 몇 번 불려도 처음 한 번만 쓴다.
    ///
    /// SDK 를 올린 뒤 completion 이 두 번 와도 continuation 을 두 번 재개해 크래시가 나지 않는다.
    /// - Parameter watchesAppReturn: 다른 앱으로 나갔다 오는 로그인이면 `true`. 콜백 없이 돌아오면 취소로 끝낸다.
    ///   앱 안 웹 로그인은 `false` 다.
    func wait<Value: Sendable>(
        watchesAppReturn: Bool = true,
        start: (@escaping @Sendable (Result<Value, SocialLoginError>) -> Void) -> Void
    ) async -> Result<Value, SocialLoginError> {
        let attempt = Attempt<Value>()
        current = attempt
        let observers = watchesAppReturn ? observeReturn(of: attempt) : []
        defer {
            observers.forEach(notificationCenter.removeObserver)
            // 시도가 겹쳤다면 뒤 시도의 콜백 표시 자리를 지우지 않는다.
            if current === attempt {
                current = nil
            }
            // 끝난 시도의 판정은 남은 대기만 건너뛴다. 이미 결과를 넘겨 `finish` 는 아무 일도 하지 않는다.
            // 겹친 다른 시도의 판정을 앞당기지 않도록 자기 시도의 것만 취소한다.
            cancellationChecks.removeValue(forKey: ObjectIdentifier(attempt))?.forEach { $0.cancel() }
        }
        return await withCheckedContinuation { continuation in
            attempt.continuation = continuation
            start { result in
                // SDK 가 어느 스레드에서 부를지 모른다. 결과는 메인 액터에서 한 번만 넘긴다.
                Task { @MainActor in attempt.finish(result) }
            }
        }
    }

    /// 어댑터가 SDK 콜백 URL 을 처리했을 때 부른다. 이후로는 취소하지 않고 SDK 결과를 기다린다.
    func callbackDidArrive() {
        current?.didReceiveCallback = true
    }

    /// 테스트 전용. 지금까지 예약된 취소 판정이 모두 끝날 때까지 기다린다.
    /// 판정이 있었다면 반드시 먼저 끝나게 해 테스트가 스케줄러 순서에 기대지 않게 한다.
    func waitForScheduledCancellationChecks() async {
        for check in cancellationChecks.values.joined() {
            await check.value
        }
    }

    private func observeReturn(of attempt: Attempt<some Any>) -> [any NSObjectProtocol] {
        let didEnterBackground = notificationCenter.addObserver(
            forName: UIApplication.didEnterBackgroundNotification,
            object: nil,
            queue: .main
        ) { _ in
            MainActor.assumeIsolated { attempt.didLeaveApp = true }
        }
        let didBecomeActive = notificationCenter.addObserver(
            forName: UIApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard attempt.didLeaveApp else { return }
                self?.scheduleCancellationCheck(for: attempt)
            }
        }
        return [didEnterBackground, didBecomeActive]
    }

    /// 콜백 URL 과 활성화 알림 중 무엇이 먼저 오든 유예 시간이 끝난 시점에 확인한다.
    private func scheduleCancellationCheck(for attempt: Attempt<some Any>) {
        let gracePeriod = callbackGracePeriod
        cancellationChecks[ObjectIdentifier(attempt), default: []].append(Task { @MainActor in
            // 취소돼도 판정은 하는 것이 맞다. 남은 대기만 건너뛴다.
            try? await Task.sleep(for: gracePeriod)
            guard !attempt.didReceiveCallback else { return }
            attempt.finish(.failure(.cancelled))
        })
    }

    enum Timing {
        static let callbackGracePeriod: Duration = .milliseconds(callbackGraceMilliseconds)
        private static let callbackGraceMilliseconds = 500
    }
}

/// 값 타입과 상관없이 콜백 도착을 표시하는 면.
@MainActor
private protocol CallbackMarking: AnyObject {
    var didReceiveCallback: Bool { get set }
}

/// 로그인 한 번의 상태. 결과는 처음 한 번만 넘긴다.
@MainActor
private final class Attempt<Value: Sendable>: CallbackMarking {
    var continuation: CheckedContinuation<Result<Value, SocialLoginError>, Never>?
    var didLeaveApp = false
    var didReceiveCallback = false

    func finish(_ result: Result<Value, SocialLoginError>) {
        continuation?.resume(returning: result)
        continuation = nil
    }
}
