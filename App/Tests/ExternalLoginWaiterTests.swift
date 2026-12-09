//
//  ExternalLoginWaiterTests.swift
//  TravelPlannerTests
//

import Domain
import Testing
@testable import TravelPlanner
import UIKit

@MainActor
@Suite("외부 앱 로그인 대기", .timeLimit(.minutes(1)))
struct ExternalLoginWaiterTests {
    private let center = NotificationCenter()

    @Test("SDK 가 결과를 주면 그 결과를 돌려준다")
    func wait_sdkFinishes_returnsResult() async {
        let waiter = ExternalLoginWaiter(notificationCenter: center, callbackGracePeriod: .zero)

        let result = await waiter.wait { finish in finish(.success("token")) }

        #expect(result == .success("token"))
    }

    /// 카카오톡에서 로그인하지 않고 돌아오면 completion 이 오지 않는다. 로그인 화면이 잠긴 채 남으면 안 된다.
    @Test("앱을 떠났다 돌아왔는데 결과가 없으면 취소로 끝난다")
    func wait_returnWithoutCallback_cancels() async {
        let waiter = ExternalLoginWaiter(notificationCenter: center, callbackGracePeriod: .zero)

        let result: Result<String, SocialLoginError> = await waiter.wait { _ in
            center.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
            center.post(name: UIApplication.didBecomeActiveNotification, object: nil)
        }

        #expect(result == .failure(.cancelled))
    }

    /// 시스템 알림 등은 백그라운드 없이 활성 상태만 바꾼다. 진행 중인 로그인을 끊으면 안 된다.
    /// 예약된 취소 판정이 모두 끝난 뒤에 결과를 줘서, 판정이 있었다면 반드시 먼저 끝나게 한다.
    @Test("백그라운드로 가지 않고 다시 활성화되면 기다린다")
    func wait_activeWithoutBackground_keepsWaiting() async {
        let waiter = ExternalLoginWaiter(notificationCenter: center, callbackGracePeriod: .zero)

        let result = await waiter.wait { finish in
            center.post(name: UIApplication.didBecomeActiveNotification, object: nil)
            Task { @MainActor in
                await waiter.waitForScheduledCancellationChecks()
                finish(.success("token"))
            }
        }

        #expect(result == .success("token"))
    }

    /// 콜백 URL 뒤에 SDK 가 네트워크로 토큰을 교환한다. 유예 시간이 지나 결과가 와도 성공을 버리면 안 된다.
    @Test("콜백 URL 이 왔으면 유예 시간이 지나도 결과를 기다린다")
    func wait_callbackArrived_waitsForResultPastGracePeriod() async {
        let waiter = ExternalLoginWaiter(notificationCenter: center, callbackGracePeriod: .zero)

        let result = await waiter.wait { finish in
            center.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
            center.post(name: UIApplication.didBecomeActiveNotification, object: nil)
            waiter.callbackDidArrive()
            Task { @MainActor in
                await waiter.waitForScheduledCancellationChecks()
                finish(.success("token"))
            }
        }

        #expect(result == .success("token"))
    }

    /// 앱 전환에서는 활성화 알림보다 콜백 URL 이 먼저 올 수 있다. 순서와 상관없이 같아야 한다.
    @Test("콜백 URL 이 활성화보다 먼저 와도 결과를 기다린다")
    func wait_callbackBeforeActive_waitsForResult() async {
        let waiter = ExternalLoginWaiter(notificationCenter: center, callbackGracePeriod: .zero)

        let result = await waiter.wait { finish in
            center.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
            waiter.callbackDidArrive()
            center.post(name: UIApplication.didBecomeActiveNotification, object: nil)
            Task { @MainActor in
                await waiter.waitForScheduledCancellationChecks()
                finish(.success("token"))
            }
        }

        #expect(result == .success("token"))
    }

    /// 이전 로그인의 콜백 표시가 다음 로그인에 남으면 콜백 없이 돌아와도 화면이 잠긴다.
    @Test("이전 로그인의 콜백 표시는 다음 로그인에 남지 않는다")
    func wait_callbackFromPreviousAttempt_doesNotCarryOver() async {
        let waiter = ExternalLoginWaiter(notificationCenter: center, callbackGracePeriod: .zero)
        _ = await waiter.wait { finish in
            waiter.callbackDidArrive()
            finish(.success("first"))
        }

        let result: Result<String, SocialLoginError> = await waiter.wait { _ in
            center.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
            center.post(name: UIApplication.didBecomeActiveNotification, object: nil)
        }

        #expect(result == .failure(.cancelled))
    }

    /// 앱 안 웹 로그인 중에는 다른 앱에 다녀와도 시트가 남아 있다. 콜백이 없는 것이 정상이라 끊으면 안 된다.
    @Test("앱 복귀를 보지 않는 대기는 떠났다 돌아와도 결과를 기다린다")
    func wait_notWatchingAppReturn_keepsWaitingAfterReturn() async {
        let waiter = ExternalLoginWaiter(notificationCenter: center, callbackGracePeriod: .zero)

        let result = await waiter.wait(watchesAppReturn: false) { finish in
            center.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
            center.post(name: UIApplication.didBecomeActiveNotification, object: nil)
            Task { @MainActor in
                await waiter.waitForScheduledCancellationChecks()
                finish(.success("token"))
            }
        }

        #expect(result == .success("token"))
    }

    @Test("결과를 두 번 줘도 처음 결과만 쓴다")
    func wait_finishTwice_usesFirst() async {
        let waiter = ExternalLoginWaiter(notificationCenter: center, callbackGracePeriod: .zero)

        let result = await waiter.wait { finish in
            finish(.success("first"))
            finish(.failure(.failed))
        }

        #expect(result == .success("first"))
    }
}
