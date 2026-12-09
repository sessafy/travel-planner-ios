//
//  MyView.swift
//  My
//

import DesignSystem
import MyInterface
import Navigation
import SwiftUI

/// 마이 탭 루트(시안 86:2209). 프로필, 설정, 계정.
///
/// 프로필과 마케팅 스위치는 `MyViewModel` 이 서버 내 정보로 채운다. 화면이 나타날 때마다 다시 불러온다.
/// 불러오지 못해도 설정·계정 섹션은 쓸 수 있고, "프로필 변경"만 불러오기 전까지 꺼진다.
/// "프로필 변경"과 "회원 탈퇴"는 `router`로 push 한다. "로그아웃"은 확인 없이 `onSignOut`을 기다린다.
/// 서버 응답을 기다리는 동안 로그아웃 줄에 진행 표시를 하고 계정 버튼을 잠근다.
/// 약관 및 정책·고객센터는 목적지가 없어 동작이 비어 있다.
public struct MyView: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다. 다시 그려지며 새로 받은 값은 버린다.
    public init(viewModel: MyViewModel, router: any Routing, onSignOut: @escaping () async -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.router = router
        self.onSignOut = onSignOut
    }

    @State private var viewModel: MyViewModel
    private let router: any Routing
    private let onSignOut: () async -> Void

    @State private var isSigningOut = false
    @Environment(\.theme) private var theme

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(String(localized: "마이", bundle: .module))
                    .appText(\.titleMedium, color: \.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, Layout.titleTopPadding)
                profile
                    .padding(.top, Layout.profileTopSpacing)
                settings
                    .padding(.top, Layout.sectionTopSpacing)
                account
                    .padding(.top, Layout.sectionTopSpacing)
            }
            .padding(.horizontal, Layout.horizontalPadding)
            .padding(.bottom, Layout.bottomPadding)
        }
        .background(theme.colors.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .task {
            await viewModel.load()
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

    private var profile: some View {
        HStack(spacing: Layout.profileSpacing) {
            profileSummary
                .frame(maxWidth: .infinity, minHeight: Layout.avatarDiameter, alignment: .leading)
            Button(String(localized: "프로필 변경", bundle: .module)) {
                router.push(MyRoute.profileEdit)
            }
            .buttonStyle(.appCapsule)
            .disabled(loadedState == nil)
        }
    }

    @ViewBuilder
    private var profileSummary: some View {
        switch viewModel.phase {
        case .loading:
            ProgressView()
                .accessibilityLabel(String(localized: "프로필 불러오는 중", bundle: .module))
        case .failed:
            Button(String(localized: "다시 시도", bundle: .module)) {
                Task { await viewModel.load() }
            }
            .buttonStyle(.appCapsule)
        case let .loaded(state):
            HStack(spacing: Layout.profileSpacing) {
                MyAvatarView(avatar: state.avatar, diameter: Layout.avatarDiameter)
                VStack(alignment: .leading, spacing: Layout.profileTextSpacing) {
                    Text(state.nickname)
                        .appText(\.headline, color: \.textPrimary)
                    Text(state.accountSummary)
                        .appText(\.caption, color: \.textSecondary)
                }
            }
        }
    }

    private var loadedState: MyViewState? {
        guard case let .loaded(state) = viewModel.phase else { return nil }
        return state
    }

    /// 스위치는 바로 바뀌고 저장은 ViewModel 이 한다. 화면이 사라져도 저장을 취소하지 않는다.
    private var isMarketingAgreed: Binding<Bool> {
        Binding {
            loadedState?.isMarketingAgreed ?? false
        } set: { isAgreed in
            Task { await viewModel.setMarketingAgreed(isAgreed) }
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

    private var settings: some View {
        VStack(alignment: .leading, spacing: 0) {
            AppSectionHeader(title: String(localized: "설정", bundle: .module))
            Toggle(String(localized: "마케팅 정보 수신", bundle: .module), isOn: isMarketingAgreed)
                .toggleStyle(.appSwitch)
                .disabled(loadedState == nil || viewModel.isSavingMarketing)
                .frame(minHeight: theme.metrics.minimumHitTarget)
            AppDivider()
            rowButton(String(localized: "약관 및 정책", bundle: .module)) {}
            AppDivider()
            rowButton(String(localized: "고객센터", bundle: .module)) {}
        }
    }

    private var account: some View {
        VStack(alignment: .leading, spacing: 0) {
            AppSectionHeader(title: String(localized: "계정", bundle: .module))
            accountButton(String(localized: "로그아웃", bundle: .module), color: \.textPrimary) {
                signOut()
            }
            .overlay(alignment: .trailing) {
                if isSigningOut {
                    ProgressView()
                        .accessibilityLabel(String(localized: "로그아웃 중", bundle: .module))
                }
            }
            AppDivider()
            accountButton(String(localized: "회원 탈퇴", bundle: .module), color: \.textSecondary) {
                router.push(MyRoute.withdraw)
            }
        }
        .disabled(isSigningOut)
    }

    /// 응답을 기다리는 동안 다시 누를 수 없다. 화면이 사라져도 끝까지 기다리도록 취소하지 않는다.
    private func signOut() {
        guard !isSigningOut else { return }
        isSigningOut = true
        Task {
            await onSignOut()
            isSigningOut = false
        }
    }

    /// 행 전체를 누를 수 있게 크기와 hit 영역을 라벨 안에 둔다. 버튼 바깥에 두면 글자만 눌린다.
    private func accountButton(
        _ title: String,
        color: KeyPath<ColorTokens, Color>,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .appText(\.bodyLarge, color: color)
                .frame(maxWidth: .infinity, minHeight: theme.metrics.minimumHitTarget, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func rowButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            AppListRow(title: title)
        }
        .buttonStyle(.plain)
    }

    private enum Layout {
        static let horizontalPadding: CGFloat = 20
        static let titleTopPadding: CGFloat = 16
        static let profileTopSpacing: CGFloat = 24
        static let profileSpacing: CGFloat = 14
        static let profileTextSpacing: CGFloat = 4
        static let avatarDiameter: CGFloat = 56
        static let sectionTopSpacing: CGFloat = 32
        static let bottomPadding: CGFloat = 24
    }
}

#Preview {
    NavigationStack {
        MyView(viewModel: MyViewModel(memberRepository: PreviewMemberRepository()), router: Router()) {}
    }
    .theme(.standard)
}
