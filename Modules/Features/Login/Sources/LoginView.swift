//
//  LoginView.swift
//  Login
//

import DesignSystem
import Domain
import SwiftUI

/// 로그인 화면(디자인 최종 02_1.2). 소셜 로그인 버튼을 누르면 `LoginViewModel` 이 로그인한다.
///
/// 로그인 중에는 버튼을 모두 잠그고 누른 버튼에 진행 표시를 한다. 실패는 알림으로 보여 준다.
/// 버튼은 아래에 붙고 위 콘텐츠와 일러스트는 남는 높이를 나눠 갖는다.
/// 화면이 작아 다 들어가지 않으면 스크롤된다.
public struct LoginView: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다. 다시 그려지며 새로 받은 값은 버린다.
    /// - Parameter onReviewLogin: 심사용 로그인 버튼을 눌렀을 때. `nil` 이면 버튼을 그리지 않는다.
    ///   앱 설정이 늦게 와도 반영되도록 `viewModel` 이 아니라 뷰의 값으로 받는다.
    public init(viewModel: LoginViewModel, onReviewLogin: (() -> Void)? = nil) {
        _viewModel = State(initialValue: viewModel)
        self.onReviewLogin = onReviewLogin
    }

    @State private var viewModel: LoginViewModel
    private let onReviewLogin: (() -> Void)?

    @Environment(\.theme) private var theme

    public var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    header
                    Spacer(minLength: Layout.minimumGap)
                    AppIllustrationImage(.traveler)
                        .frame(width: Layout.illustrationWidth, height: Layout.illustrationHeight)
                    Spacer(minLength: Layout.minimumGap)
                    buttons
                        .padding(.bottom, Layout.buttonsBottomSpacing)
                }
                .padding(.horizontal, Layout.horizontalPadding)
                .frame(minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(theme.colors.background.ignoresSafeArea())
        .appAlert(
            viewModel.failure?.title ?? "",
            isPresented: isShowingFailure,
            message: viewModel.failure?.message
        )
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
        VStack(alignment: .leading, spacing: 0) {
            AppTag(text: String(localized: "함께 쓰는 여행 플래너", bundle: .module), shape: .capsule)
            Text(String(localized: "어디 갈지는 같이,\n정리는 한 번에.", bundle: .module))
                .appText(\.display, color: \.textPrimary)
                .padding(.top, Layout.headlineTopSpacing)
                .accessibilityAddTraits(.isHeader)
            Text(String(localized: "후보를 모으고 반응을 보고, 일정을 확정해요.", bundle: .module))
                .appText(\.bodySmall, color: \.textSecondary)
                .padding(.top, Layout.subtitleTopSpacing)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, Layout.topPadding)
    }

    private var buttons: some View {
        VStack(spacing: Layout.buttonSpacing) {
            ForEach(LoginOption.allCases, id: \.self) { option in
                SocialLoginButton(option: option) {
                    Task { await viewModel.signIn(with: option) }
                }
                // 버튼이 글자와 함께 커지므로, 문구가 폭을 넘지 않는 크기까지만 키운다.
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .overlay(alignment: .trailing) {
                    if viewModel.signingInOption == option {
                        ProgressView()
                            .padding(.trailing, Layout.progressTrailingPadding)
                            .accessibilityLabel(String(localized: "로그인 중", bundle: .module))
                    }
                }
            }
            if let onReviewLogin {
                Button(String(localized: "심사용 로그인", bundle: .module), action: onReviewLogin)
                    .buttonStyle(.appTextButton)
            }
        }
        .disabled(viewModel.signingInOption != nil)
    }

    private enum Layout {
        static let horizontalPadding: CGFloat = 28
        /// 안전 영역 위에서 태그까지. 디자인 최종(02_1.2)은 상태 표시줄 47 아래 20 이다.
        static let topPadding: CGFloat = 20
        static let headlineTopSpacing: CGFloat = 11
        static let subtitleTopSpacing: CGFloat = 13
        static let illustrationWidth: CGFloat = 190
        static let illustrationHeight: CGFloat = 179
        /// 작은 화면에서도 일러스트 위아래에 남기는 최소 간격.
        static let minimumGap: CGFloat = 24
        static let buttonSpacing: CGFloat = 10
        /// 안전 영역 아래 끝에서 마지막 버튼까지. 시안(2)보다 조금 띄워 다른 화면 하단 버튼과 맞춘다.
        static let buttonsBottomSpacing: CGFloat = 16
        static let progressTrailingPadding: CGFloat = 16
    }
}

#Preview {
    LoginView(viewModel: LoginViewModel(
        authRepository: PreviewAuthRepository(),
        credentialProvider: PreviewCredentialProvider(),
        onSignedIn: {},
        onTermsRequired: { _ in },
        onWithdrawnMember: {}
    ))
    .theme(.standard)
}

/// 프리뷰용. 구현 타깃은 DomainTesting 에 의존할 수 없어 여기 둔다. 로그인은 끝나지 않는다.
private struct PreviewAuthRepository: AuthRepository {
    func signIn(with _: SocialCredential) async throws(AuthError) -> SignInResult {
        throw .unavailable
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

/// 프리뷰용. 모든 제공자가 설정되지 않은 것으로 본다.
private struct PreviewCredentialProvider: SocialCredentialProviding {
    @MainActor
    func credential(for _: SocialProvider) async throws(SocialLoginError) -> SocialCredential {
        throw .notConfigured
    }

    @MainActor
    func clearLocalTokens() async {}
}
