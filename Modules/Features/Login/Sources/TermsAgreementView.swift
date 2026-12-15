//
//  TermsAgreementView.swift
//  Login
//

import DesignSystem
import Domain
import SwiftUI

/// 로그인 뒤 push 되는 약관 동의 화면(디자인 최종 03_1.3).
///
/// 서버 약관 목록을 그린다. "전체 동의"는 모든 항목을 함께 켜고 끈다. 필수 항목이 모두 켜져야
/// "동의하고 시작"이 켜지고, 누르면 `TermsAgreementViewModel` 이 가입 또는 재동의를 보낸다.
/// "보기"는 약관 본문을 앱 안 웹뷰 시트(`TermsDetailView`)로 연다. 뒤로 가기는 시스템 내비게이션 막대의 버튼을 쓴다.
public struct TermsAgreementView: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다. 다시 그려지며 새로 받은 값은 버린다.
    public init(viewModel: TermsAgreementViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    @State private var viewModel: TermsAgreementViewModel
    /// "보기"로 본문을 연 항목. 시트가 닫히면 `nil` 이 된다.
    @State private var presentedDetail: TermsDetail?
    @Environment(\.theme) private var theme

    public var body: some View {
        content
            .background(theme.colors.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            // 제출 중에 떠나면 `leave()` 의 로그아웃과 진행 중인 가입·동의가 엇갈린다. 스와이프 뒤로 가기도 함께 막힌다.
            .navigationBarBackButtonHidden(viewModel.isSubmitting)
            .task { await viewModel.load() }
            .sheet(item: $presentedDetail) { detail in
                TermsDetailView(detail: detail)
            }
            .onDisappear {
                Task { await viewModel.leave() }
            }
            .alert(
                viewModel.failure?.title ?? "",
                isPresented: isShowingFailure,
                presenting: viewModel.failure
            ) { _ in
                Button(String(localized: "확인", bundle: .module), role: .cancel) {
                    viewModel.acknowledgeFailure()
                }
            } message: { failure in
                Text(failure.message)
            }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.phase {
        case .loading:
            AppLoadingView()
        case .failed:
            AppStatusView(
                icon: .offline,
                title: String(localized: "약관을 불러오지 못했어요", bundle: .module),
                message: String(localized: "연결을 확인하고 다시 시도해주세요.", bundle: .module),
                primaryAction: AppStatusAction(title: String(localized: "다시 시도", bundle: .module)) {
                    Task { await viewModel.load() }
                }
            )
        case let .loaded(selection):
            agreement(selection)
        }
    }

    /// 확인 버튼이 먼저 `acknowledgeFailure()` 를 부른다. 시스템이 닫으며 다시 불러도 이미 비어 있어 아무 일도 없다.
    private var isShowingFailure: Binding<Bool> {
        Binding {
            viewModel.failure != nil
        } set: { isShowing in
            if !isShowing {
                viewModel.acknowledgeFailure()
            }
        }
    }

    private func agreement(_ selection: TermsAgreementSelection) -> some View {
        GeometryReader { proxy in
            agreementContent(selection)
                .safeAreaInset(edge: .bottom) {
                    footer(bottomSafeAreaInset: proxy.safeAreaInsets.bottom)
                }
        }
    }

    private func agreementContent(_ selection: TermsAgreementSelection) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                allAgreement(isOn: selection.isAllSelected)
                    .padding(.top, Layout.allAgreementTopSpacing)
                VStack(spacing: 0) {
                    ForEach(selection.items) { item in
                        row(for: item, isSelected: selection.isSelected(item.id))
                    }
                }
                .padding(.horizontal, Layout.rowHorizontalPadding)
                .padding(.top, Layout.rowsTopSpacing)
            }
            .padding(.horizontal, Layout.horizontalPadding)
            .padding(.top, Layout.topPadding)
            .padding(.bottom, Layout.bottomPadding)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Layout.subtitleSpacing) {
            Text(String(localized: "서비스 이용을 위해\n약관에 동의해주세요", bundle: .module))
                .appText(\.titleMedium, color: \.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(String(localized: "닉네임은 가입하면 자동으로 만들어져요", bundle: .module))
                .appText(\.caption, color: \.textSecondary)
        }
    }

    private func allAgreement(isOn: Bool) -> some View {
        Toggle(isOn: Binding(
            get: { isOn },
            set: { _ in viewModel.toggleAll() }
        )) {
            Text(String(localized: "전체 동의", bundle: .module))
                .appText(\.headline, color: \.textPrimary)
        }
        .toggleStyle(.appCheckbox)
        .padding(.horizontal, Layout.allAgreementHorizontalPadding)
        .frame(minHeight: Layout.allAgreementHeight)
        .overlay {
            RoundedRectangle(cornerRadius: theme.metrics.radius.md, style: .continuous)
                .strokeBorder(theme.colors.border, lineWidth: theme.metrics.border.regular)
        }
    }

    private func row(for item: TermsAgreementItem, isSelected: Bool) -> some View {
        HStack(spacing: theme.metrics.spacing.sm) {
            Toggle(isOn: Binding(
                get: { isSelected },
                set: { viewModel.setSelected($0, for: item.id) }
            )) {
                Text(title(for: item))
                    .appText(\.bodyMedium, color: \.textPrimary)
            }
            .toggleStyle(.appCheckbox)

            if let detail = TermsDetail(item: item) {
                // 최소 터치 영역은 라벨 안에 둔다. 버튼 바깥의 frame 은 hit 영역을 넓히지 않는다.
                Button {
                    presentedDetail = detail
                } label: {
                    Text(String(localized: "보기", bundle: .module))
                        .appText(\.caption, color: \.textSecondary)
                        .frame(minWidth: theme.metrics.minimumHitTarget, minHeight: theme.metrics.minimumHitTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "\(item.title) 보기", bundle: .module))
            }
        }
    }

    private func title(for item: TermsAgreementItem) -> String {
        item.isRequired
            ? String(localized: "[필수] \(item.title)", bundle: .module)
            : String(localized: "[선택] \(item.title)", bundle: .module)
    }

    /// 시안처럼 버튼 아래 끝을 화면 아래 끝에서 `footerBottomFromScreenEdge` 에 둔다.
    /// 홈 인디케이터 영역(안전 영역)이 그보다 크면 안전 영역 바로 위에 둬 겹치지 않게 한다.
    private func footer(bottomSafeAreaInset: CGFloat) -> some View {
        Button {
            Task { await viewModel.submit() }
        } label: {
            if viewModel.isSubmitting {
                ProgressView()
                    .tint(theme.colors.onAccent)
                    .accessibilityLabel(String(localized: "동의 저장 중", bundle: .module))
            } else {
                Text(String(localized: "동의하고 시작", bundle: .module))
            }
        }
        .buttonStyle(.appPrimary(size: .large))
        .disabled(!viewModel.canSubmit)
        .padding(.horizontal, Layout.footerHorizontalPadding)
        .padding(.top, Layout.footerTopPadding)
        .padding(.bottom, max(Layout.footerBottomFromScreenEdge - bottomSafeAreaInset, 0))
        .background(theme.colors.background)
    }

    private enum Layout {
        static let horizontalPadding: CGFloat = 24
        static let topPadding: CGFloat = 12
        static let bottomPadding: CGFloat = 16
        static let subtitleSpacing: CGFloat = 8
        static let allAgreementTopSpacing: CGFloat = 28
        static let allAgreementHeight: CGFloat = 54
        static let allAgreementHorizontalPadding: CGFloat = 14
        static let rowsTopSpacing: CGFloat = 10
        static let rowHorizontalPadding: CGFloat = 14
        static let footerHorizontalPadding: CGFloat = 20
        static let footerTopPadding: CGFloat = 8
        /// 시안(03_1.3): 버튼 아래 끝에서 화면 아래 끝까지 32.
        static let footerBottomFromScreenEdge: CGFloat = 32
    }
}

#Preview {
    NavigationStack {
        TermsAgreementView(viewModel: TermsAgreementViewModel(
            purpose: .reagreement,
            authRepository: PreviewAuthRepository(),
            termsRepository: PreviewTermsRepository(),
            onCompleted: {},
            onRestartSignIn: {}
        ))
    }
    .theme(.standard)
}

/// 프리뷰용. 구현 타깃은 DomainTesting 에 의존할 수 없어 여기 둔다.
private struct PreviewTermsRepository: TermsRepository {
    func fetchTerms() async throws(TermsError) -> [Terms] {
        [
            Terms(
                id: PreviewTerms.serviceID,
                kind: .service,
                title: String(localized: "서비스 이용약관", bundle: .module),
                version: PreviewTerms.version,
                isRequired: true,
                contentURL: nil
            ),
            Terms(
                id: PreviewTerms.privacyID,
                kind: .privacy,
                title: String(localized: "개인정보처리방침", bundle: .module),
                version: PreviewTerms.version,
                isRequired: true,
                contentURL: nil
            ),
        ]
    }

    func agree(_: [TermsAgreement]) async throws(TermsError) {}
}

private enum PreviewTerms {
    static let serviceID: Int64 = 1
    static let privacyID: Int64 = 2
    static let version = 1
}

/// 프리뷰용. 아무 일도 하지 않는다.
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
