//
//  MyView.swift
//  My
//

import DesignSystem
import LoginInterface
import MyInterface
import Navigation
import SwiftUI

/// 마이 탭 루트(시안 36_8.1). 프로필, 설정, 계정.
///
/// 프로필은 `MyViewModel` 이 서버 내 정보로 채운다. 화면이 나타날 때마다 다시 불러온다.
/// 불러오지 못해도 설정·계정 섹션은 쓸 수 있고, "프로필 변경"만 불러오기 전까지 꺼진다.
/// "프로필 변경"과 "회원 탈퇴"는 `router`로 push 한다. "로그아웃"은 알럿으로 한 번 확인한 뒤 `onSignOut`을 기다린다.
/// 서버 응답을 기다리는 동안 로그아웃 줄에 진행 표시를 하고 계정 버튼을 잠근다.
/// "약관 및 정책"은 서비스 이용약관 시트(`LoginRoute.serviceTerms`)를 띄운다.
/// "고객센터"는 `supportMailURL`(mailto)로 메일 앱을 연다. 열 수 없으면(메일 앱 없음) 주소를 알림으로 보여 준다.
public struct MyView: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다. 다시 그려지며 새로 받은 값은 버린다.
    public init(
        viewModel: MyViewModel,
        router: any Routing,
        supportMailURL: URL,
        onSignOut: @escaping () async -> Void
    ) {
        _viewModel = State(initialValue: viewModel)
        self.router = router
        self.supportMailURL = supportMailURL
        self.onSignOut = onSignOut
    }

    @State private var viewModel: MyViewModel
    private let router: any Routing
    private let supportMailURL: URL
    private let onSignOut: () async -> Void

    @State private var isSigningOut = false
    @State private var signOutDialog: AppDialog?
    @State private var isShowingMailUnavailable = false
    @Environment(\.openURL) private var openURL
    @Environment(\.theme) private var theme

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(String(localized: "마이", bundle: .module))
                    .appText(\.titleSmall, color: \.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, Layout.titleTopPadding)
                profile
                    .padding(.top, Layout.profileTopSpacing)
                settings
                    .padding(.top, Layout.firstSectionTopSpacing)
                account
                    .padding(.top, Layout.sectionTopSpacing)
            }
            .padding(.horizontal, Layout.horizontalPadding)
            .padding(.bottom, Layout.bottomPadding)
        }
        .background(theme.colors.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .alert(String(localized: "메일 앱을 열 수 없어요", bundle: .module), isPresented: $isShowingMailUnavailable) {
            Button(String(localized: "확인", bundle: .module), role: .cancel) {}
        } message: {
            Text(String(localized: "\(supportAddress)로 문의해주세요.", bundle: .module))
        }
        .task {
            await viewModel.load()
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
                        .appText(\.bodySmall, color: \.textSecondary)
                }
            }
        }
    }

    /// mailto URL 의 받는 사람 부분.
    private var supportAddress: String {
        supportMailURL.absoluteString.replacingOccurrences(of: Mail.scheme, with: "")
    }

    private var loadedState: MyViewState? {
        guard case let .loaded(state) = viewModel.phase else { return nil }
        return state
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionLabel(String(localized: "설정", bundle: .module))
            rowButton(String(localized: "약관 및 정책", bundle: .module), color: \.textPrimary, showsChevron: true) {
                router.present(LoginRoute.serviceTerms, style: .sheet)
            }
            rowButton(String(localized: "고객센터", bundle: .module), color: \.textPrimary, showsChevron: true) {
                openURL(supportMailURL) { accepted in
                    isShowingMailUnavailable = !accepted
                }
            }
        }
    }

    private var account: some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionLabel(String(localized: "계정", bundle: .module))
            rowButton(String(localized: "로그아웃", bundle: .module), color: \.textPrimary) {
                signOutDialog = AppDialog(
                    title: String(localized: "로그아웃할까요?", bundle: .module),
                    confirmTitle: String(localized: "로그아웃", bundle: .module),
                    onConfirm: signOut
                )
            }
            .overlay(alignment: .trailing) {
                if isSigningOut {
                    ProgressView()
                        .accessibilityLabel(String(localized: "로그아웃 중", bundle: .module))
                }
            }
            rowButton(String(localized: "회원 탈퇴", bundle: .module), color: \.textSecondary) {
                router.push(MyRoute.withdraw)
            }
        }
        .disabled(isSigningOut)
        .appDialog($signOutDialog, presentation: .alert)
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

    /// 섹션 이름. 시안은 행보다 작은 회색 글자다.
    private func sectionLabel(_ title: String) -> some View {
        Text(title)
            .appText(\.caption, color: \.textSecondary)
            .accessibilityAddTraits(.isHeader)
            .padding(.bottom, Layout.sectionLabelBottomSpacing)
    }

    /// 행 전체를 누를 수 있게 크기와 hit 영역을 라벨 안에 둔다. 버튼 바깥에 두면 글자만 눌린다.
    /// 시안의 행은 구분선이 없고 이동하는 행에만 화살표가 있다.
    private func rowButton(
        _ title: String,
        color: KeyPath<ColorTokens, Color>,
        showsChevron: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: theme.metrics.spacing.md) {
                Text(title)
                    .appText(\.bodyLarge, color: color)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if showsChevron {
                    AppChevron()
                }
            }
            .frame(minHeight: Layout.rowHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private enum Mail {
        static let scheme = "mailto:"
    }

    private enum Layout {
        static let horizontalPadding: CGFloat = 20
        static let titleTopPadding: CGFloat = 17
        static let profileTopSpacing: CGFloat = 20
        static let profileSpacing: CGFloat = 14
        static let profileTextSpacing: CGFloat = 2
        static let avatarDiameter: CGFloat = 64
        /// 프로필 아래 첫 섹션 이름까지.
        static let firstSectionTopSpacing: CGFloat = 44
        /// 앞 섹션 마지막 행 아래 다음 섹션 이름까지.
        static let sectionTopSpacing: CGFloat = 26
        static let sectionLabelBottomSpacing: CGFloat = 4
        static let rowHeight: CGFloat = 54
        static let bottomPadding: CGFloat = 24
    }
}

#Preview {
    NavigationStack {
        MyView(
            viewModel: MyViewModel(memberRepository: PreviewMemberRepository()),
            router: Router(),
            supportMailURL: PreviewValue.supportMailURL
        ) {}
    }
    .theme(.standard)
}

private enum PreviewValue {
    /// 프리뷰는 메일 앱을 열지 않는다. 행을 눌러도 "메일 앱을 열 수 없어요"가 뜬다.
    static let supportMailURL = URL(filePath: "/")
}
