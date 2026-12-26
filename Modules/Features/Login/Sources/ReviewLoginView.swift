//
//  ReviewLoginView.swift
//  Login
//

import DesignSystem
import Domain
import SwiftUI

/// 앱스토어 심사자가 아이디·비밀번호로 로그인하는 화면. 로그인 화면의 "심사용 로그인" 버튼이 push 한다.
///
/// 시안이 없어 공통 입력 필드와 버튼으로 그렸다. 뒤로 가기는 시스템 내비게이션 막대의 버튼을 쓴다.
public struct ReviewLoginView: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다. 다시 그려지며 새로 받은 값은 버린다.
    public init(viewModel: ReviewLoginViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    @State private var viewModel: ReviewLoginViewModel
    @Environment(\.theme) private var theme

    public var body: some View {
        ScrollView {
            VStack(spacing: theme.metrics.spacing.lg) {
                fields
                submitButton
            }
            .padding(.horizontal, theme.metrics.spacing.screenHorizontal)
            .padding(.vertical, theme.metrics.spacing.lg)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(theme.colors.background.ignoresSafeArea())
        .navigationTitle(String(localized: "심사용 로그인", bundle: .module))
        .navigationBarTitleDisplayMode(.inline)
        // 로그인 중에 떠나면 로그인 화면에서 갑자기 홈으로 넘어간다. 스와이프 뒤로 가기도 함께 막힌다.
        .navigationBarBackButtonHidden(viewModel.isSigningIn)
        .appAlert(
            viewModel.failure?.title ?? "",
            isPresented: isShowingFailure,
            message: viewModel.failure?.message
        )
    }

    private var fields: some View {
        VStack(spacing: theme.metrics.spacing.lg) {
            AppTextField(
                title: String(localized: "아이디", bundle: .module),
                placeholder: String(localized: "아이디", bundle: .module),
                text: $viewModel.loginID,
                keyboardType: .asciiCapable,
                textContentType: .username
            )
            AppTextField(
                title: String(localized: "비밀번호", bundle: .module),
                placeholder: String(localized: "비밀번호", bundle: .module),
                text: $viewModel.password,
                isSecure: true,
                textContentType: .password,
                submitLabel: .go,
                onSubmit: submit
            )
        }
        .textInputAutocapitalization(.never)
        .autocorrectionDisabled()
        .disabled(viewModel.isSigningIn)
    }

    private var submitButton: some View {
        Button(action: submit) {
            if viewModel.isSigningIn {
                ProgressView()
                    .accessibilityLabel(String(localized: "로그인 중", bundle: .module))
            } else {
                Text(String(localized: "로그인", bundle: .module))
            }
        }
        .buttonStyle(.appPrimary(size: .large))
        .disabled(!viewModel.canSubmit)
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

    private func submit() {
        Task { await viewModel.signIn() }
    }
}

#Preview {
    NavigationStack {
        ReviewLoginView(viewModel: ReviewLoginViewModel(repository: PreviewReviewAuthRepository(), onSignedIn: {}))
    }
    .theme(.standard)
}

/// 프리뷰용. 구현 타깃은 DomainTesting 에 의존할 수 없어 여기 둔다.
private struct PreviewReviewAuthRepository: ReviewAuthRepository {
    func signInForReview(loginID _: String, password _: String) async throws(ReviewSignInError) {
        throw .rejected
    }
}
