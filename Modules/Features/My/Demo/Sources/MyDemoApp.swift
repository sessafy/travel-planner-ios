//
//  MyDemoApp.swift
//  MyDemo
//
//  My 만 띄우는 데모 앱. 값을 보관하는 데모 회원 저장소와 스텁 인증을 주입한다. 로그아웃·탈퇴는 알림으로 알린다.
//  앱의 RootView 가 하는 일(스택 생성, Route → 화면 매핑)을 My 범위에서만 흉내 낸다.
//

import DesignSystem
import Domain
import DomainTesting
import My
import MyInterface
import Navigation
import SwiftUI

@main
struct MyDemoApp: App {
    init() {
        do {
            try FontRegistrar.registerBundledFonts()
        } catch {
            // 데모는 시스템 폰트로라도 화면을 보여 준다. 개발 중에는 바로 드러낸다.
            assertionFailure("번들 폰트를 등록하지 못했습니다: \(error)")
        }
    }

    @State private var router = Router()
    private let memberRepository = DemoMemberRepository()
    @State private var didSignOut = false

    var body: some Scene {
        WindowGroup {
            NavigationStack(path: $router.path) {
                MyView(viewModel: MyViewModel(memberRepository: memberRepository), router: router) { didSignOut = true }
                    .navigationDestination(for: MyRoute.self) { route in
                        screen(for: route)
                    }
            }
            .alert("로그인 화면으로 돌아갑니다", isPresented: $didSignOut) {}
            .theme(.standard)
        }
    }

    /// 앱의 `AppContainer+My` 와 같은 매핑.
    @ViewBuilder
    private func screen(for route: MyRoute) -> some View {
        switch route {
        case .profileEdit:
            MyProfileEditView(viewModel: MyProfileEditViewModel(memberRepository: memberRepository) {
                router.pop()
            })
        case .withdraw:
            MyWithdrawView(
                state: .sample,
                viewModel: MyWithdrawViewModel(
                    memberRepository: memberRepository,
                    authRepository: DemoAuthRepository { didSignOut = true },
                    credentialProvider: StubSocialCredentialProvider()
                )
            )
        }
    }
}

/// 받은 프로필·마케팅 동의를 보관해 돌려준다. 다시 불러와도 바꾼 값이 보인다. 첫 값은 `Member.sample` 이다.
private actor DemoMemberRepository: MemberRepository {
    private var member = Member.sample

    func fetchMe() async throws(MemberError) -> Member {
        member
    }

    func updateProfile(nickname: String, profile: MemberProfile) async throws(MemberError) -> Member {
        member = Member(
            id: member.id,
            nickname: nickname,
            profile: profile,
            provider: member.provider,
            isMarketingAgreed: member.isMarketingAgreed
        )
        return member
    }

    func updateMarketingAgreement(_ agreed: Bool) async throws(MemberError) -> Member {
        member = Member(
            id: member.id,
            nickname: member.nickname,
            profile: member.profile,
            provider: member.provider,
            isMarketingAgreed: agreed
        )
        return member
    }
}

/// 데모에는 앱의 세션 상태 구독이 없어, 탈퇴에 성공하면 알림으로 알린다. 나머지는 스텁에 맡긴다.
private struct DemoAuthRepository: AuthRepository {
    private let base = StubAuthRepository()
    private let onWithdrawn: @MainActor @Sendable () -> Void

    init(onWithdrawn: @escaping @MainActor @Sendable () -> Void) {
        self.onWithdrawn = onWithdrawn
    }

    func signIn(with credential: SocialCredential) async throws(AuthError) -> SignInResult {
        try await base.signIn(with: credential)
    }

    func signUp(with token: SignupToken, agreements: [TermsAgreement]) async throws(AuthError) {
        try await base.signUp(with: token, agreements: agreements)
    }

    func signOut() async throws(AuthError) {
        try await base.signOut()
    }

    func withdraw(naverAccessToken: String?) async throws(AuthError) {
        try await base.withdraw(naverAccessToken: naverAccessToken)
        await onWithdrawn()
    }

    func sessionStatuses() async -> AsyncStream<SessionStatus> {
        await base.sessionStatuses()
    }
}
