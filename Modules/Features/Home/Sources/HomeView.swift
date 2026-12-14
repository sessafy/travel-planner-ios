//
//  HomeView.swift
//  Home
//

import DesignSystem
import Navigation
import SwiftUI
import TripInterface

/// 홈 탭 루트. 인사, 초대코드·새 여행 카드, 계획 중인 여행, 확정된 여행.
/// 여행이 하나도 없으면(`HomeViewState.isEmpty`) 앱 이름만 있는 앱바와 빈 상태 본문(`HomeEmptyContent`)을 그린다.
///
/// 목록은 `HomeViewModel` 이 읽는다. 처음 읽는 동안은 진행 표시를, 실패하면 다시 시도 버튼을 그린다.
/// 당겨서 새로고침하는 동안에는 목록을 그대로 둔다. 여행이 바뀌면(만들기·수정·삭제·나가기) 목록을 다시 읽는다.
///
/// "새 여행 만들기"와 카드·행은 `router`로 `TripRoute`를 push 한다. 초대코드를 제출하면 초대 화면(`TripRoute.invitation`)을
/// 전체 화면 모달로 띄운다(딥링크와 같은 경로). "전체 보기"는 아직 동작이 없다.
public struct HomeView: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다. 다시 그려지며 새로 받은 값은 버린다.
    public init(viewModel: HomeViewModel, router: any Routing) {
        _viewModel = State(initialValue: viewModel)
        self.router = router
    }

    @State private var viewModel: HomeViewModel
    private let router: any Routing

    @Environment(\.theme) private var theme

    public var body: some View {
        Group {
            switch viewModel.state {
            case .loading:
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .failed:
                failureBody
            case let .loaded(state, _):
                HomeContent(state: state, router: router) {
                    await viewModel.refresh()
                }
            }
        }
        .background(theme.colors.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .task { await viewModel.load() }
        .task { await viewModel.observeChanges() }
        .alert(
            String(localized: "목록을 새로 고치지 못했어요", bundle: .module),
            isPresented: isShowingFailure
        ) {
            Button(String(localized: "확인", bundle: .module), role: .cancel) {}
        } message: {
            Text(String(localized: "잠시 후 다시 시도해주세요.", bundle: .module))
        }
    }

    private var failureBody: some View {
        VStack(spacing: Layout.failureSpacing) {
            Text(String(localized: "여행 목록을 불러오지 못했어요", bundle: .module))
                .appText(\.bodyMediumStrong, color: \.textPrimary)
            Button(String(localized: "다시 시도", bundle: .module)) {
                Task { await viewModel.load() }
            }
            .buttonStyle(.appPrimary(size: .large))
        }
        .padding(.horizontal, Layout.failureHorizontalPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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

    private enum Layout {
        static let failureSpacing: CGFloat = 16
        static let failureHorizontalPadding: CGFloat = 20
    }
}

/// 목록을 읽은 뒤의 홈 본문. 하위 뷰는 표시 값(`HomeViewState`)만 받는다.
private struct HomeContent: View {
    let state: HomeViewState
    let router: any Routing
    let refresh: () async -> Void

    @State private var inviteCode = ""
    @Environment(\.theme) private var theme

    var body: some View {
        if state.isEmpty {
            emptyBody
        } else {
            tripsBody
        }
    }

    /// 앱바는 위에 붙고 빈 상태 본문은 남는 높이의 가운데에 온다. 화면이 작으면 스크롤된다.
    /// 내용이 화면에 다 들어가도 당겨서 새로고침할 수 있도록 바운스를 크기에 맞추지 않는다.
    private var emptyBody: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    appName
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, Layout.appBarTopPadding)
                    Spacer(minLength: Layout.emptyMinimumGap)
                    HomeEmptyContent(router: router)
                    Spacer(minLength: Layout.emptyMinimumGap)
                }
                .padding(.horizontal, Layout.horizontalPadding)
                .frame(minHeight: proxy.size.height)
            }
            .refreshable { await refresh() }
        }
    }

    private var tripsBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                appBar
                    .padding(.horizontal, Layout.horizontalPadding)
                    .padding(.top, Layout.appBarTopPadding)
                header
                    .padding(.horizontal, Layout.horizontalPadding)
                    .padding(.top, Layout.headerTopPadding)
                actionCard
                    .padding(.horizontal, Layout.horizontalPadding)
                if !state.plannedTrips.isEmpty {
                    plannedSection
                        .padding(.top, Layout.sectionTopPadding)
                }
                if !state.confirmedTrips.isEmpty {
                    confirmedSection
                        .padding(.horizontal, Layout.horizontalPadding)
                        .padding(.top, Layout.sectionTopPadding)
                }
            }
            .padding(.bottom, Layout.bottomPadding)
        }
        .refreshable { await refresh() }
    }

    private var appName: some View {
        Text(String(localized: "[앱 이름]", bundle: .module))
            .appText(\.titleSmall, color: \.accentText)
    }

    private var appBar: some View {
        HStack {
            appName
            Spacer()
            Button {} label: {
                Image(.profile)
                    .appIcon(\.md)
                    .foregroundStyle(theme.colors.textPrimary)
            }
            .accessibilityLabel(String(localized: "프로필", bundle: .module))
        }
    }

    /// 인사 두 줄과 오른쪽 일러스트. 일러스트 아래 끝이 액션 카드 위 끝에 닿는다(시안).
    private var header: some View {
        HStack(alignment: .bottom, spacing: 0) {
            Text(greeting)
                .appText(\.display, color: \.textPrimary)
                .accessibilityAddTraits(.isHeader)
                .padding(.bottom, Layout.greetingBottomPadding)
            Spacer(minLength: 0)
            // 에셋은 Home 리소스 번들에 있어 Tuist 접근자로 읽는다(`Image(.homeCap)`은 메인 번들을 찾는다).
            HomeAsset.homeCap.swiftUIImage
                .resizable()
                .scaledToFit()
                .frame(width: Layout.capWidth, height: Layout.capHeight)
                .accessibilityHidden(true)
        }
    }

    private var greeting: String {
        guard let nickname = state.nickname else {
            return String(localized: "안녕하세요,\n이번엔 어디로 가요?", bundle: .module)
        }
        return String(localized: "\(nickname) 님,\n이번엔 어디로 가요?", bundle: .module)
    }

    /// 다듬은 코드가 있으면 초대 화면을 띄우고 칸을 비운다. 비어 있으면 아무것도 하지 않는다.
    private func submitInviteCode() {
        guard let code = HomeInviteCode.normalized(inviteCode) else { return }
        inviteCode = ""
        router.present(TripRoute.invitation(code: code), style: .fullScreenCover)
    }

    private var actionCard: some View {
        VStack(spacing: Layout.actionSpacing) {
            HStack(spacing: Layout.inviteIconSpacing) {
                Image(.link)
                    .appIcon(\.sm)
                    .foregroundStyle(theme.colors.textTertiary)
                    .accessibilityHidden(true)
                TextField(
                    String(localized: "초대코드", bundle: .module),
                    text: $inviteCode,
                    prompt: Text(String(localized: "초대코드를 입력하고 참여하기", bundle: .module))
                        .foregroundStyle(theme.colors.textTertiary)
                )
                .appText(\.bodyMedium, color: \.textPrimary)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .submitLabel(.join)
                .onSubmit(submitInviteCode)
            }
            .frame(height: Layout.inviteRowHeight, alignment: .top)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(theme.colors.border)
                    .frame(height: theme.metrics.border.regular)
            }

            Button(String(localized: "새 여행 만들기", bundle: .module)) {
                router.push(TripRoute.create)
            }
            .buttonStyle(.appPrimary(size: .large))
        }
        .padding(Layout.actionCardPadding)
        .background(theme.colors.background, in: actionCardShape)
        .overlay(actionCardShape.strokeBorder(theme.colors.border, lineWidth: theme.metrics.border.regular))
        .shadow(
            color: theme.colors.textPrimary.opacity(Layout.shadowOpacity),
            radius: Layout.shadowRadius,
            y: Layout.shadowY
        )
    }

    private var actionCardShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Layout.actionCardCornerRadius, style: .continuous)
    }

    private var plannedSection: some View {
        VStack(alignment: .leading, spacing: Layout.sectionTitleSpacing) {
            HStack(alignment: .firstTextBaseline) {
                sectionTitle(String(localized: "계획 중인 여행", bundle: .module))
                Spacer()
                Button(String(localized: "전체 보기", bundle: .module)) {}
                    .buttonStyle(.plain)
                    .appText(\.caption, color: \.textSecondary)
            }
            .padding(.horizontal, Layout.horizontalPadding)

            // 두 장이 한 화면에 들어가고 더 있으면 옆으로 넘긴다.
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: Layout.cardSpacing) {
                    ForEach(state.plannedTrips) { trip in
                        TripCard(trip: trip) { router.push(TripRoute.detail(id: trip.id)) }
                            .containerRelativeFrame(
                                .horizontal,
                                count: Layout.visibleCardCount,
                                spacing: Layout.cardSpacing
                            )
                    }
                }
                .scrollTargetLayout()
            }
            .contentMargins(.horizontal, Layout.horizontalPadding, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        }
    }

    private var confirmedSection: some View {
        VStack(alignment: .leading, spacing: Layout.sectionTitleSpacing) {
            sectionTitle(String(localized: "확정된 여행", bundle: .module))
            VStack(spacing: 0) {
                ForEach(state.confirmedTrips) { trip in
                    ConfirmedTripRow(trip: trip) { router.push(TripRoute.detail(id: trip.id)) }
                }
            }
        }
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .appText(\.headline, color: \.textPrimary)
            .accessibilityAddTraits(.isHeader)
    }

    private enum Layout {
        static let horizontalPadding: CGFloat = 20
        static let appBarTopPadding: CGFloat = 16
        static let headerTopPadding: CGFloat = 19
        static let greetingBottomPadding: CGFloat = 9
        static let capWidth: CGFloat = 92
        static let capHeight: CGFloat = 94
        static let actionCardPadding: CGFloat = 15
        static let actionCardCornerRadius: CGFloat = 14
        static let actionSpacing: CGFloat = 10
        static let inviteRowHeight: CGFloat = 41
        static let inviteIconSpacing: CGFloat = 8
        static let shadowOpacity: Double = 0.05
        static let shadowRadius: CGFloat = 4
        static let shadowY: CGFloat = 4
        static let sectionTopPadding: CGFloat = 28
        static let sectionTitleSpacing: CGFloat = 12
        static let cardSpacing: CGFloat = 12
        static let visibleCardCount = 2
        static let bottomPadding: CGFloat = 24
        /// 빈 상태 본문 위아래에 남기는 최소 간격.
        static let emptyMinimumGap: CGFloat = 24
    }
}

#Preview {
    NavigationStack {
        HomeContent(state: .sample, router: Router()) {}
    }
    .theme(.standard)
}

#Preview("빈 상태") {
    NavigationStack {
        HomeContent(state: .emptySample, router: Router()) {}
    }
    .theme(.standard)
}
