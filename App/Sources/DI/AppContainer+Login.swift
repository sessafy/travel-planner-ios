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

    /// 로그인 화면. 어느 버튼을 누르든 약관 동의를 push 한다.
    ///
    /// 실제 인증은 아직 없다. 로그인 상태는 메모리에만 있어 앱을 다시 켜면 스플래시부터 시작한다.
    /// DEBUG 에서는 실행 인자로 흐름을 바꾼다(`UITestLaunchArgument`).
    /// - `skipOnboarding`: 약관 없이 바로 로그인을 마친다(기존 UI 스모크 경로).
    /// - `sampleWithdrawnAccount`: 탈퇴 계정 차단 시트를 띄운다. 판정할 서버가 아직 없다.
    func makeLoginView(router: any Routing, session: any SessionControlling) -> some View {
        let arguments = ProcessInfo.processInfo.arguments
        return LoginView { _ in
            #if DEBUG
                if arguments.contains(UITestLaunchArgument.skipOnboarding) {
                    session.completeSignIn()
                    return
                }
                if arguments.contains(UITestLaunchArgument.sampleWithdrawnAccount) {
                    router.present(LoginRoute.withdrawnAccount, style: .sheet)
                    return
                }
            #endif
            router.push(LoginRoute.termsAgreement)
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    /// `LoginRoute` 를 화면으로 바꾼다. 로그인 흐름 스택의 push 든 그 위의 모달이든 여기를 거친다.
    ///
    /// - Parameters:
    ///   - router: 이 화면이 놓일 문맥의 `Routing`. 시트를 닫는 데 쓴다.
    ///   - session: 약관에 동의하면 로그인을 마친다.
    @ViewBuilder
    func makeView(for route: LoginRoute, router: any Routing, session: any SessionControlling) -> some View {
        switch route {
        case .termsAgreement:
            TermsAgreementView(state: .sample) { session.completeSignIn() }
        case .withdrawnAccount:
            WithdrawnAccountSheet(router: router)
        }
    }
}
