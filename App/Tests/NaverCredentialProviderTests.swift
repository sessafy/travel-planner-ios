//
//  NaverCredentialProviderTests.swift
//  TravelPlannerTests
//

import Domain
import Foundation
import Testing
@testable import TravelPlanner
import UIKit

/// 어떤 로그인 경로에서 콜백 없는 복귀를 취소로 보는지 고정한다. 실제 SDK 대신 `SDK` 를 바꿔 끼운다.
@MainActor
@Suite("네이버 로그인 경로", .timeLimit(.minutes(1)))
struct NaverCredentialProviderTests {
    private let center = NotificationCenter()
    private let callbackURL = URL(string: "travelplannernaverlogin://callback")

    /// 네이버 앱이 없으면 앱 안 웹 로그인이다. 사용자가 다른 앱에 다녀와도 로그인이 끊기면 안 된다.
    @Test
    func credential_앱없이떠났다돌아옴_결과를기다림() async throws {
        let waiter = makeWaiter()
        let provider = NaverCredentialProvider(
            sdk: sdk(canUseNaverApp: false) { deliver in
                leaveAndReturn()
                Task { @MainActor in
                    await waiter.waitForScheduledCancellationChecks()
                    deliver(.success("token"))
                }
            },
            waiter: waiter
        )

        let credential = try await provider.credential(for: .naver)

        #expect(credential == .naver(accessToken: "token"))
    }

    /// 네이버 앱에서 로그인하지 않고 돌아오면 completion 이 오지 않는다. 화면이 잠긴 채 남으면 안 된다.
    @Test
    func credential_앱으로나갔다콜백없이돌아옴_취소() async {
        let provider = NaverCredentialProvider(
            sdk: sdk(canUseNaverApp: true) { _ in leaveAndReturn() },
            waiter: makeWaiter()
        )

        await #expect(throws: SocialLoginError.cancelled) {
            try await provider.credential(for: .naver)
        }
    }

    /// SDK 가 콜백 URL 을 처리했으면 토큰 교환이 끝날 때까지 기다린다.
    @Test
    func handle_SDK가처리함_결과를기다림() async throws {
        let url = try #require(callbackURL)
        let waiter = makeWaiter()
        var provider: NaverCredentialProvider?
        provider = NaverCredentialProvider(
            sdk: sdk(canUseNaverApp: true, handlesURL: true) { deliver in
                center.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
                #expect(provider?.handle(url) == true)
                center.post(name: UIApplication.didBecomeActiveNotification, object: nil)
                Task { @MainActor in
                    await waiter.waitForScheduledCancellationChecks()
                    deliver(.success("token"))
                }
            },
            waiter: waiter
        )

        let credential = try await #require(provider).credential(for: .naver)

        #expect(credential == .naver(accessToken: "token"))
    }

    /// 네이버 콜백이 아닌 URL 은 콜백 도착으로 치지 않는다.
    @Test
    func handle_SDK가처리하지않음_취소() async throws {
        let url = try #require(callbackURL)
        var provider: NaverCredentialProvider?
        provider = NaverCredentialProvider(
            sdk: sdk(canUseNaverApp: true, handlesURL: false) { _ in
                center.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
                #expect(provider?.handle(url) == false)
                center.post(name: UIApplication.didBecomeActiveNotification, object: nil)
            },
            waiter: makeWaiter()
        )
        let naver = try #require(provider)

        await #expect(throws: SocialLoginError.cancelled) {
            try await naver.credential(for: .naver)
        }
    }

    // MARK: - 토큰 정리

    /// 탈퇴 뒤 정리는 SDK 의 클라이언트 토큰 삭제 한 번이다.
    @Test
    func clearLocalTokens_호출됨_SDK로그아웃한번() async {
        let counter = LogoutCounter()
        let provider = NaverCredentialProvider(
            sdk: sdk(canUseNaverApp: false, logout: { counter.count += 1 }) { deliver in deliver(.failure(.failed)) },
            waiter: makeWaiter()
        )

        await provider.clearLocalTokens()

        #expect(counter.count == 1)
    }

    private func makeWaiter() -> ExternalLoginWaiter {
        ExternalLoginWaiter(notificationCenter: center, callbackGracePeriod: .zero)
    }

    private func leaveAndReturn() {
        center.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
        center.post(name: UIApplication.didBecomeActiveNotification, object: nil)
    }

    private func sdk(
        canUseNaverApp: Bool,
        handlesURL: Bool = false,
        logout: @escaping @MainActor () -> Void = {},
        requestLogin: @escaping @MainActor (@escaping @Sendable (Result<String, SocialLoginError>) -> Void) -> Void
    ) -> NaverCredentialProvider.SDK {
        NaverCredentialProvider.SDK(
            canUseNaverApp: { canUseNaverApp },
            requestLogin: requestLogin,
            handleURL: { _ in handlesURL },
            logout: logout
        )
    }
}

/// SDK 로그아웃 대역이 불린 횟수.
@MainActor
private final class LogoutCounter {
    var count = 0
}
