//
//  NaverCredentialProvider.swift
//  TravelPlanner
//

import Domain
import Foundation
import NidThirdPartyLogin
import UIKit

/// 네이버 SDK 로 access token 을 받는다. 네이버 앱이 있으면 앱으로, 없으면 앱 안 브라우저로 로그인한다.
///
/// 받은 토큰은 서버에 보내기만 하고 앱이 보관하지 않는다. 회원 탈퇴 때 서버가 쓰는 현재 토큰은 SDK 가 보관한다.
/// SDK 호출은 `SDK` 로 주입한다. 테스트 타깃은 SDK 를 import 할 수 없어 우리 타입으로만 바꿔 끼운다.
///
/// SDK 에 refresh token 이 남아 있으면 앱 로그인 경로에서도 네이버 앱을 열지 않고 네트워크로 갱신만 한다.
/// 이때는 콜백 URL 이 없어, 갱신 중에 사용자가 다른 앱에 다녀오면 대기기가 취소로 끝낸다.
/// 드문 경우이고 다시 누르면 되므로 받아들인다(결정 S1).
@MainActor
final class NaverCredentialProvider: SocialCredentialProviding {
    /// - Parameter sdk: 기본값은 실제 SDK 다. 먼저 `configureSDK(_:)` 를 불러야 한다.
    init(sdk: SDK = .live, waiter: ExternalLoginWaiter = ExternalLoginWaiter()) {
        self.sdk = sdk
        self.waiter = waiter
    }

    private let sdk: SDK
    private let waiter: ExternalLoginWaiter

    /// SDK 를 초기화한다. 키가 모두 있을 때 앱 시작 때 한 번만 부른다.
    static func configureSDK(_ configuration: NaverLoginConfiguration) {
        NidOAuth.shared.initialize(
            appName: configuration.appName,
            clientId: configuration.clientID,
            clientSecret: configuration.clientSecret,
            urlScheme: configuration.urlScheme
        )
    }

    func credential(for _: SocialProvider) async throws(SocialLoginError) -> SocialCredential {
        // 네이버 앱으로 나가면 콜백 없이 돌아올 때 대기기가 `.cancelled` 로 끝낸다.
        // 앱이 없으면 SDK 가 앱 안 웹 로그인으로 넘어간다. 시트가 남아 있으므로 취소 판정을 하지 않는다.
        let result: Result<String, SocialLoginError> = await waiter.wait(
            watchesAppReturn: sdk.canUseNaverApp()
        ) { finish in
            sdk.requestLogin(finish)
        }
        return try .naver(accessToken: result.get())
    }

    func clearLocalTokens() async {
        // 클라이언트 토큰만 지운다. 서버 연결 해제(`disconnect`)는 탈퇴 때 서버가 맡는다.
        sdk.logout()
    }

    private nonisolated static func result(from result: Result<LoginResult, NidError>) -> Result<String, SocialLoginError> {
        switch result {
        case let .success(login):
            .success(login.accessToken.tokenString)
        case .failure(.clientError(.canceledByUser)):
            .failure(.cancelled)
        case .failure:
            .failure(.failed)
        }
    }

    /// 어댑터가 쓰는 SDK 호출. 로그인 결과는 이미 우리 타입으로 바꿔 넘긴다.
    struct SDK {
        /// SDK 가 네이버 앱으로 로그인할지와 같은 기준.
        let canUseNaverApp: @MainActor () -> Bool
        let requestLogin: @MainActor (@escaping @Sendable (Result<String, SocialLoginError>) -> Void) -> Void
        /// SDK 가 URL 을 처리했으면 `true`.
        let handleURL: @MainActor (URL) -> Bool
        /// 이 기기의 SDK 토큰을 지운다. 동기.
        let logout: @MainActor () -> Void

        static let live = SDK(
            canUseNaverApp: {
                guard let url = URL(string: NaverApp.thirdLoginURL) else { return false }
                return UIApplication.shared.canOpenURL(url)
            },
            requestLogin: { deliver in
                NidOAuth.shared.requestLogin { result in
                    deliver(NaverCredentialProvider.result(from: result))
                }
            },
            handleURL: { url in
                NidOAuth.shared.handleURL(url)
            },
            logout: {
                NidOAuth.shared.logout()
            }
        )
    }
}

extension NaverCredentialProvider: SocialLoginURLHandling {
    func handle(_ url: URL) -> Bool {
        guard sdk.handleURL(url) else { return false }
        // 콜백이 왔으니 SDK 의 토큰 교환이 끝날 때까지 기다린다(`ExternalLoginWaiter`).
        waiter.callbackDidArrive()
        return true
    }
}

private enum NaverApp {
    /// 네이버 앱 로그인 스킴. `LSApplicationQueriesSchemes` 에 등록돼 있다.
    static let thirdLoginURL = "naversearchthirdlogin://"
}
