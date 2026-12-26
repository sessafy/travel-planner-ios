//
//  LoginDemoApp.swift
//  LoginDemo
//
//  Login 화면만 띄우는 데모 앱. 첫 화면에서 스플래시·로그인·탈퇴 차단 팝업으로 간다.
//  로그인 버튼은 스텁 인증(처음 온 사람)으로 로그인해 약관 동의를 push 하고, 동의하면 알림으로 알린다.
//  앱의 RootView 가 하는 일(스택 생성, Route → 화면 매핑, 라우터 모달 표시)을 Login 범위에서만 흉내 낸다.
//

import DesignSystem
import Domain
import DomainTesting
import Login
import LoginInterface
import Navigation
import SwiftUI

@main
struct LoginDemoApp: App {
    init() {
        do {
            try FontRegistrar.registerBundledFonts()
        } catch {
            // 데모는 시스템 폰트로라도 화면을 보여 준다. 개발 중에는 바로 드러낸다.
            assertionFailure("번들 폰트를 등록하지 못했습니다: \(error)")
        }
    }

    @State private var router = Router()
    @State private var isShowingSplash = false
    @State private var isShowingLogin = false
    @State private var didAgree = false

    var body: some Scene {
        WindowGroup {
            NavigationStack(path: $router.path) {
                List {
                    Button("스플래시") { isShowingSplash = true }
                    Button("로그인 → 약관 동의") { isShowingLogin = true }
                    Button("약관 동의(가입)") {
                        router.push(LoginRoute.termsAgreement(.signUp(signupToken: DemoValue.signupToken)))
                    }
                    Button("약관 동의(재동의)") { router.push(LoginRoute.termsAgreement(.reagreement)) }
                    Button("심사용 로그인(실패)") { router.push(LoginRoute.reviewLogin) }
                    Button("탈퇴 계정 차단 팝업") { router.present(LoginRoute.withdrawnAccount, style: .popup) }
                    Button("서비스 이용약관 시트") { router.present(LoginRoute.serviceTerms, style: .sheet) }
                }
                .navigationTitle("Login Demo")
                .navigationDestination(for: LoginRoute.self) { route in
                    screen(for: route)
                }
                .navigationDestination(isPresented: $isShowingLogin) {
                    LoginView(viewModel: LoginViewModel(
                        authRepository: DemoValue.firstVisitAuth,
                        credentialProvider: StubSocialCredentialProvider(),
                        onSignedIn: { didAgree = true },
                        onTermsRequired: { router.push(LoginRoute.termsAgreement($0)) },
                        onWithdrawnMember: { router.present(LoginRoute.withdrawnAccount, style: .popup) }
                    ), onReviewLogin: { router.push(LoginRoute.reviewLogin) })
                        .toolbar(.hidden, for: .navigationBar)
                }
            }
            .fullScreenCover(isPresented: $isShowingSplash) {
                SplashView()
                    .onTapGesture { isShowingSplash = false }
            }
            .sheet(item: modal(.sheet)) { modal in
                NavigationStack { screen(for: modal.route) }
            }
            .appPopup(item: modal(.popup)) { modal in
                screen(for: modal.route)
            }
            .appPopupHost()
            .alert("동의하고 시작", isPresented: $didAgree) {}
            .theme(.standard)
        }
    }

    /// 앱의 `AppContainer+Login` 과 같은 매핑. 데모에는 모달 문맥이 하나뿐이라 라우터도 하나다.
    @ViewBuilder
    private func screen(for route: LoginRoute) -> some View {
        switch route {
        case let .termsAgreement(purpose):
            TermsAgreementView(viewModel: TermsAgreementViewModel(
                purpose: purpose,
                authRepository: StubAuthRepository(),
                termsRepository: StubTermsRepository(),
                onCompleted: { didAgree = true },
                onRestartSignIn: { router.popToRoot() }
            ))
        case .reviewLogin:
            ReviewLoginView(viewModel: ReviewLoginViewModel(
                repository: StubReviewAuthRepository(result: .failure(.rejected)),
                onSignedIn: {}
            ))
        case .withdrawnAccount:
            WithdrawnAccountPopup(router: router, supportMailURL: DemoValue.supportMailURL)
        case .serviceTerms:
            ServiceTermsView(viewModel: ServiceTermsViewModel(termsRepository: StubTermsRepository()), router: router)
        }
    }

    /// `Router.presented` 중 방식이 `style` 인 것을 `item` 바인딩으로 바꾼다. 닫히면 라우터에 알린다.
    private func modal(_ style: PresentationStyle) -> Binding<DemoModal?> {
        Binding {
            guard let presented = router.presented, presented.style == style,
                  let route = presented.route.base as? LoginRoute
            else { return nil }
            return DemoModal(route: route)
        } set: { newValue in
            if newValue == nil, router.presented?.style == style {
                router.dismiss()
            }
        }
    }
}

/// 라우터가 띄운 모달 하나. Route 가 같으면 같은 모달로 본다.
private struct DemoModal: Identifiable {
    let route: LoginRoute

    var id: LoginRoute {
        route
    }
}

private enum DemoValue {
    /// 데모는 실제 고객센터로 메일을 보내지 않는다. 메일 앱을 열지 못해 "메일 앱을 열 수 없어요"가 뜬다.
    static let supportMailURL = URL(filePath: "/")
    /// 처음 온 사람으로 로그인되는 스텁. 로그인하면 약관 동의로 간다.
    static let firstVisitAuth = StubAuthRepository(
        signInResult: .success(.signupRequired(SignupToken(signupToken)))
    )
    static let signupToken = "demo-signup-token"
}
