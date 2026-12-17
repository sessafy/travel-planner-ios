//
//  MyWithdrawView.swift
//  My
//

import DesignSystem
import Domain
import SwiftUI

/// 회원 탈퇴(시안 38_8.3). 안내를 보여 주고 "위 내용을 확인했어요"를 켜야 "탈퇴하기"가 켜진다.
///
/// "탈퇴하기"는 확인 팝업 없이 `MyWithdrawViewModel` 로 탈퇴한다(시안에 팝업이 없다). 실패는 알림으로 보인다.
/// 성공하면 App 의 세션 상태 구독이 로그인 화면으로 보낸다.
/// 앱 안에서 탈퇴를 시작할 수 있어야 한다는 App Review 5.1.1(v)를 위해 마이에서 두 번 만에 닿게 둔다.
public struct MyWithdrawView: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다. 다시 그려지며 새로 받은 값은 버린다.
    public init(state: MyWithdrawViewState, viewModel: MyWithdrawViewModel) {
        self.state = state
        _viewModel = State(initialValue: viewModel)
    }

    private let state: MyWithdrawViewState

    @State private var viewModel: MyWithdrawViewModel
    @State private var isConfirmed = false
    @Environment(\.theme) private var theme

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                notices
                    .padding(.top, Layout.noticesTopSpacing)
                Toggle(String(localized: "위 내용을 확인했어요", bundle: .module), isOn: $isConfirmed)
                    .toggleStyle(.appCheckbox)
                    .padding(.top, Layout.confirmTopSpacing)
            }
            .padding(.horizontal, Layout.horizontalPadding)
            .padding(.top, Layout.topPadding)
            .padding(.bottom, Layout.bottomPadding)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(theme.colors.background.ignoresSafeArea())
        .navigationTitle(String(localized: "회원 탈퇴", bundle: .module))
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(viewModel.isWithdrawing)
        .safeAreaInset(edge: .bottom) {
            footer
        }
        .alert(
            viewModel.failure?.title ?? "",
            isPresented: isShowingFailure,
            presenting: viewModel.failure
        ) { _ in
            Button(String(localized: "확인", bundle: .module), role: .cancel) {}
        } message: { failure in
            Text(failure.message)
        }
    }

    private var isShowingFailure: Binding<Bool> {
        Binding {
            viewModel.failure != nil
        } set: { isShowing in
            if !isShowing {
                viewModel.failure = nil
            }
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            Text(String(localized: "탈퇴하기 전에\n확인해주세요", bundle: .module))
                .appText(\.titleMedium, color: \.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: theme.metrics.spacing.md)
            AppIllustrationImage(.tired)
                .frame(width: Layout.illustrationWidth, height: Layout.illustrationHeight)
        }
    }

    /// 시안은 구분선 없이 보라 점과 문장을 띄워 늘어놓는다. 긴 문장은 점 오른쪽에서 줄을 바꾼다.
    private var notices: some View {
        VStack(alignment: .leading, spacing: Layout.noticeSpacing) {
            ForEach(state.notices, id: \.self) { notice in
                HStack(alignment: .firstTextBaseline, spacing: Layout.bulletSpacing) {
                    Text(String(localized: "·", bundle: .module))
                        .appText(\.bodyMediumStrong, color: \.accentText)
                        .accessibilityHidden(true)
                    Text(notice)
                        .appText(\.bodyMedium, color: \.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var footer: some View {
        Button {
            withdraw()
        } label: {
            if viewModel.isWithdrawing {
                ProgressView()
                    .tint(theme.colors.onAccent)
                    .accessibilityLabel(String(localized: "탈퇴 처리 중", bundle: .module))
            } else {
                Text(String(localized: "탈퇴하기", bundle: .module))
            }
        }
        .buttonStyle(.appPrimary(size: .large))
        .disabled(!isConfirmed || viewModel.isWithdrawing)
        .padding(.horizontal, Layout.footerHorizontalPadding)
        .padding(.top, Layout.footerTopPadding)
        .padding(.bottom, Layout.footerBottomPadding)
        .background(theme.colors.background)
    }

    /// 응답을 기다리는 동안 다시 누를 수 없다. 화면이 사라져도 끝까지 기다리도록 취소하지 않는다.
    private func withdraw() {
        Task { await viewModel.withdraw() }
    }

    private enum Layout {
        static let horizontalPadding: CGFloat = 24
        static let topPadding: CGFloat = 24
        static let bottomPadding: CGFloat = 16
        static let illustrationWidth: CGFloat = 96
        static let illustrationHeight: CGFloat = 54
        static let noticesTopSpacing: CGFloat = 36
        static let noticeSpacing: CGFloat = 22
        static let bulletSpacing: CGFloat = 8
        static let confirmTopSpacing: CGFloat = 42
        static let footerHorizontalPadding: CGFloat = 20
        static let footerTopPadding: CGFloat = 8
        /// 안전 영역 위 여백. 디자인 최종보다 조금 넉넉하게 둔다.
        static let footerBottomPadding: CGFloat = 16
    }
}

#Preview {
    NavigationStack {
        MyWithdrawView(
            state: .sample,
            viewModel: MyWithdrawViewModel(
                memberRepository: PreviewMemberRepository(),
                authRepository: PreviewAuthRepository(),
                credentialProvider: PreviewCredentialProvider()
            )
        )
    }
    .theme(.standard)
}

/// 프리뷰용. 탈퇴는 아무것도 하지 않고 성공한다.
private struct PreviewAuthRepository: AuthRepository {
    func signIn(with _: SocialCredential) async throws(AuthError) -> SignInResult {
        .completed
    }

    func signUp(with _: SignupToken, agreements _: [TermsAgreement]) async throws(AuthError) {}

    func signOut() async throws(AuthError) {}

    func withdraw(naverAccessToken _: String?) async throws(AuthError) {}
    func signedInProvider() async -> SocialProvider? {
        nil
    }

    func sessionStatuses() async -> AsyncStream<SessionStatus> {
        AsyncStream { $0.finish() }
    }
}

/// 프리뷰 회원은 카카오라 부르지 않는다.
private struct PreviewCredentialProvider: SocialCredentialProviding {
    @MainActor
    func credential(for _: SocialProvider) async throws(SocialLoginError) -> SocialCredential {
        throw .notConfigured
    }

    @MainActor
    func clearLocalTokens() async {}
}
