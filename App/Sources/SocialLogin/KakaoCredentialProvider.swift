//
//  KakaoCredentialProvider.swift
//  TravelPlanner
//

import Domain
import Foundation
import KakaoSDKAuth
import KakaoSDKCommon
import KakaoSDKUser

/// 카카오 SDK 로 access token 을 받는다. 카카오톡으로 먼저 시도하고, 카카오톡을 열 수 없으면 카카오계정(웹)으로 로그인한다.
///
/// 받은 토큰은 서버에 보내기만 하고 앱이 보관하지 않는다. SDK 자체 보관은 SDK 가 한다.
/// SDK 호출은 `SDK` 로 주입한다. 테스트 타깃은 SDK 를 import 할 수 없어 우리 타입으로만 바꿔 끼운다.
@MainActor
final class KakaoCredentialProvider: SocialCredentialProviding {
    /// - Parameter sdk: 기본값은 실제 SDK 다. 먼저 `configureSDK(appKey:)` 를 불러야 한다.
    init(sdk: SDK = .live, waiter: ExternalLoginWaiter = ExternalLoginWaiter()) {
        self.sdk = sdk
        self.waiter = waiter
    }

    private let sdk: SDK
    private let waiter: ExternalLoginWaiter

    /// SDK 를 초기화한다. 앱 키가 있을 때 앱 시작 때 한 번만 부른다.
    static func configureSDK(appKey: String) {
        KakaoSDK.initSDK(appKey: appKey)
    }

    func credential(for _: SocialProvider) async throws(SocialLoginError) -> SocialCredential {
        var outcome = await loginWithKakaoTalk()
        if case .kakaoTalkUnavailable = outcome {
            outcome = await loginWithKakaoAccount()
        }
        switch outcome {
        case let .success(accessToken):
            return .kakao(accessToken: accessToken)
        case .cancelled:
            throw .cancelled
        case .kakaoTalkUnavailable, .failed:
            throw .failed
        }
    }

    func clearLocalTokens() async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            sdk.logout { continuation.resume() }
        }
    }

    private func loginWithKakaoTalk() async -> Outcome {
        // 카카오톡으로 나갔다 콜백 없이 돌아오면 completion 이 오지 않는다. 대기기가 취소로 끝낸다.
        let result: Result<Outcome, SocialLoginError> = await waiter.wait { finish in
            sdk.loginWithKakaoTalk { finish(.success($0)) }
        }
        return Self.outcome(fromWaiter: result)
    }

    private func loginWithKakaoAccount() async -> Outcome {
        // 앱 안 웹 로그인. 사용자가 다른 앱에 다녀와도 시트가 남아 있으므로 취소 판정을 하지 않는다.
        let result: Result<Outcome, SocialLoginError> = await waiter.wait(watchesAppReturn: false) { finish in
            sdk.loginWithKakaoAccount { finish(.success($0)) }
        }
        return Self.outcome(fromWaiter: result)
    }

    /// 대기기 결과를 로그인 결과로 바꾼다. 콜백 없이 돌아온 취소는 사용자 취소다.
    nonisolated static func outcome(fromWaiter result: Result<Outcome, SocialLoginError>) -> Outcome {
        switch result {
        case let .success(outcome):
            outcome
        case .failure(.cancelled):
            .cancelled
        case .failure(.notConfigured), .failure(.failed):
            .failed
        }
    }

    private nonisolated static func outcome(token: OAuthToken?, error: (any Error)?) -> Outcome {
        if let token {
            return .success(token.accessToken)
        }
        switch error as? SdkError {
        case let .ClientFailed(reason, _) where reason == .NotSupported:
            // 카카오톡이 없거나 열지 못했다. SDK 가 권하는 대로 카카오계정 로그인으로 넘어간다.
            return .kakaoTalkUnavailable
        case let .ClientFailed(reason, _) where reason == .Cancelled:
            return .cancelled
        case let .AuthFailed(reason, _) where reason == .AccessDenied:
            // 동의 화면에서 취소했다.
            return .cancelled
        default:
            return .failed
        }
    }

    enum Outcome: Equatable, Sendable {
        case success(String)
        case kakaoTalkUnavailable
        case cancelled
        case failed
    }

    /// 어댑터가 쓰는 SDK 호출. 결과는 이미 `Outcome` 으로 바꿔 넘긴다.
    struct SDK {
        typealias Login = @MainActor (@escaping @Sendable (Outcome) -> Void) -> Void

        let loginWithKakaoTalk: Login
        let loginWithKakaoAccount: Login
        /// 카카오톡 로그인 콜백 URL 이고 SDK 가 처리했으면 `true`.
        let handleURL: @MainActor (URL) -> Bool
        /// 이 기기의 SDK 토큰을 지운다. 끝나면 결과와 상관없이 부른다.
        let logout: @MainActor (@escaping @Sendable () -> Void) -> Void

        static let live = SDK(
            loginWithKakaoTalk: { deliver in
                UserApi.shared.loginWithKakaoTalk { token, error in
                    deliver(KakaoCredentialProvider.outcome(token: token, error: error))
                }
            },
            loginWithKakaoAccount: { deliver in
                UserApi.shared.loginWithKakaoAccount { token, error in
                    deliver(KakaoCredentialProvider.outcome(token: token, error: error))
                }
            },
            handleURL: { url in
                AuthApi.isKakaoTalkLoginUrl(url) && AuthController.handleOpenUrl(url: url)
            },
            logout: { done in
                // 에러는 무시한다. SDK 는 서버 호출이 실패해도 로컬 토큰을 지우고,
                // 탈퇴 뒤에는 서버가 이미 연결을 끊어 서버 로그아웃 호출이 실패하는 게 예상된 일이다.
                UserApi.shared.logout { _ in done() }
            }
        )
    }
}

extension KakaoCredentialProvider: SocialLoginURLHandling {
    func handle(_ url: URL) -> Bool {
        guard sdk.handleURL(url) else { return false }
        // 콜백이 왔으니 SDK 의 토큰 교환이 끝날 때까지 기다린다(`ExternalLoginWaiter`).
        waiter.callbackDidArrive()
        return true
    }
}
