//
//  KakaoCredentialProviderTests.swift
//  TravelPlannerTests
//

import Domain
import Foundation
import Testing
@testable import TravelPlanner
import UIKit

/// 결과 매핑과 로그인 경로별 취소 판정을 고정한다. 실제 SDK 대신 `SDK` 를 바꿔 끼운다.
@MainActor
@Suite("카카오 로그인", .timeLimit(.minutes(1)))
struct KakaoCredentialProviderTests {
    private let center = NotificationCenter()
    private let callbackURL = URL(string: "kakaotest://oauth")

    // MARK: - 결과 매핑

    /// 카카오톡에서 콜백 없이 돌아온 것은 사용자 취소다. 실패로 바꾸면 이유 없는 오류 알림이 뜬다.
    @Test
    func outcomeFromWaiter_대기기취소_사용자취소() {
        #expect(KakaoCredentialProvider.outcome(fromWaiter: .failure(.cancelled)) == .cancelled)
    }

    @Test
    func outcomeFromWaiter_SDK결과_그대로() {
        #expect(KakaoCredentialProvider.outcome(fromWaiter: .success(.success("token"))) == .success("token"))
    }

    @Test(arguments: [SocialLoginError.failed, .notConfigured])
    func outcomeFromWaiter_그밖의실패_실패(error: SocialLoginError) {
        #expect(KakaoCredentialProvider.outcome(fromWaiter: .failure(error)) == .failed)
    }

    // MARK: - 로그인 경로

    /// 카카오톡으로 나갔다 로그인하지 않고 돌아오면 completion 이 오지 않는다. 화면이 잠긴 채 남으면 안 된다.
    @Test
    func credential_카카오톡에서콜백없이돌아옴_취소() async {
        let provider = KakaoCredentialProvider(
            sdk: sdk(kakaoTalk: { _ in leaveAndReturn() }),
            waiter: makeWaiter()
        )

        await #expect(throws: SocialLoginError.cancelled) {
            try await provider.credential(for: .kakao)
        }
    }

    /// 카카오톡이 없으면 앱 안 웹 로그인이다. 사용자가 다른 앱에 다녀와도 로그인이 끊기면 안 된다.
    @Test
    func credential_카카오톡없이계정로그인중떠났다돌아옴_결과를기다림() async throws {
        let waiter = makeWaiter()
        let provider = KakaoCredentialProvider(
            sdk: sdk(
                kakaoTalk: { deliver in deliver(.kakaoTalkUnavailable) },
                kakaoAccount: { deliver in
                    leaveAndReturn()
                    Task { @MainActor in
                        await waiter.waitForScheduledCancellationChecks()
                        deliver(.success("token"))
                    }
                }
            ),
            waiter: waiter
        )

        let credential = try await provider.credential(for: .kakao)

        #expect(credential == .kakao(accessToken: "token"))
    }

    /// SDK 가 콜백 URL 을 처리했으면 토큰 교환이 끝날 때까지 기다린다.
    @Test
    func handle_SDK가처리함_결과를기다림() async throws {
        let url = try #require(callbackURL)
        let waiter = makeWaiter()
        var provider: KakaoCredentialProvider?
        provider = KakaoCredentialProvider(
            sdk: sdk(handlesURL: true, kakaoTalk: { deliver in
                center.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
                #expect(provider?.handle(url) == true)
                center.post(name: UIApplication.didBecomeActiveNotification, object: nil)
                Task { @MainActor in
                    await waiter.waitForScheduledCancellationChecks()
                    deliver(.success("token"))
                }
            }),
            waiter: waiter
        )

        let credential = try await #require(provider).credential(for: .kakao)

        #expect(credential == .kakao(accessToken: "token"))
    }

    /// 카카오 로그인 콜백이 아닌 URL 은 콜백 도착으로 치지 않는다.
    @Test
    func handle_SDK가처리하지않음_취소() async throws {
        let url = try #require(callbackURL)
        var provider: KakaoCredentialProvider?
        provider = KakaoCredentialProvider(
            sdk: sdk(handlesURL: false, kakaoTalk: { _ in
                center.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
                #expect(provider?.handle(url) == false)
                center.post(name: UIApplication.didBecomeActiveNotification, object: nil)
            }),
            waiter: makeWaiter()
        )
        let kakao = try #require(provider)

        await #expect(throws: SocialLoginError.cancelled) {
            try await kakao.credential(for: .kakao)
        }
    }

    // MARK: - 토큰 정리

    /// 탈퇴 뒤 정리는 SDK 로그아웃 한 번이다. 서버 호출이 실패해도 SDK 가 로컬 토큰을 지운다.
    @Test
    func clearLocalTokens_호출됨_SDK로그아웃한번() async {
        let counter = LogoutCounter()
        let provider = KakaoCredentialProvider(
            sdk: sdk(kakaoTalk: { deliver in deliver(.failed) }, logout: { done in
                counter.count += 1
                done()
            }),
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
        handlesURL: Bool = false,
        kakaoTalk: @escaping KakaoCredentialProvider.SDK.Login,
        kakaoAccount: @escaping KakaoCredentialProvider.SDK.Login = { deliver in deliver(.failed) },
        logout: @escaping @MainActor (@escaping @Sendable () -> Void) -> Void = { done in done() }
    ) -> KakaoCredentialProvider.SDK {
        KakaoCredentialProvider.SDK(
            loginWithKakaoTalk: kakaoTalk,
            loginWithKakaoAccount: kakaoAccount,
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
