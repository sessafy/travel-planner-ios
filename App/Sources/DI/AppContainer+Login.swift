//
//  AppContainer+Login.swift
//  TravelPlanner
//

import Foundation
import Login
import LoginInterface
import Navigation
import SwiftUI

extension AppContainer {
    /// 시작 단계 `.splash` 에서 보이는 화면. 언제 넘어갈지는 `RootView` 가 정한다.
    func makeSplashView() -> SplashView {
        SplashView()
    }

    /// 로그인 화면. 소셜 로그인 결과에 따라 탭·약관·탈퇴 계정 팝업으로 보낸다.
    /// 심사용 로그인 버튼은 앱 설정이 켰을 때만 보인다. 설정을 받지 못하면 숨긴다.
    func makeLoginView(router: any Routing, session: any SessionControlling) -> some View {
        LoginView(viewModel: LoginViewModel(
            authRepository: authRepository,
            credentialProvider: socialCredentialProvider,
            onSignedIn: { session.completeSignIn() },
            onTermsRequired: { router.push(LoginRoute.termsAgreement($0)) },
            onWithdrawnMember: { router.present(LoginRoute.withdrawnAccount, style: .popup) }
        ), onReviewLogin: appConfigStore.isReviewLoginEnabled ? { router.push(LoginRoute.reviewLogin) } : nil)
            .toolbar(.hidden, for: .navigationBar)
    }

    /// 소셜 로그인 SDK 의 콜백 URL 이면 처리하고 `true`. 아니면 딥링크로 넘긴다.
    func handleSocialLoginURL(_ url: URL) -> Bool {
        socialLoginURLHandlers.contains { $0.handle(url) }
    }

    /// `LoginRoute` 를 화면으로 바꾼다. 로그인 흐름 스택의 push 든 그 위의 모달이든 여기를 거친다.
    ///
    /// - Parameters:
    ///   - router: 이 화면이 놓일 문맥의 `Routing`. 시트·팝업을 닫는 데 쓴다.
    ///   - session: 약관 동의(가입·재동의)를 마치면 로그인을 마친다.
    @ViewBuilder
    func makeView(for route: LoginRoute, router: any Routing, session: any SessionControlling) -> some View {
        switch route {
        case let .termsAgreement(purpose):
            TermsAgreementView(viewModel: TermsAgreementViewModel(
                purpose: purpose,
                authRepository: authRepository,
                termsRepository: termsRepository,
                onCompleted: { session.completeSignIn() },
                // 가입 토큰 만료·이미 가입됨. 로그인 화면에서 소셜 로그인부터 다시 한다.
                onRestartSignIn: { router.popToRoot() }
            ))
        case .reviewLogin:
            ReviewLoginView(viewModel: ReviewLoginViewModel(
                repository: reviewAuthRepository,
                onSignedIn: { session.completeSignIn() }
            ))
        case .withdrawnAccount:
            WithdrawnAccountPopup(router: router, supportMailURL: AppConfiguration.supportMailURL)
        case .serviceTerms:
            ServiceTermsView(viewModel: ServiceTermsViewModel(termsRepository: termsRepository), router: router)
        }
    }
}
