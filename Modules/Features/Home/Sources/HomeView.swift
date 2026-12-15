//
//  HomeView.swift
//  Home
//

import DesignSystem
import Navigation
import SwiftUI
import TripInterface

/// 홈 탭 루트(시안 06_2.2). 인사, 새 여행 만들기, "내 여행" 두 열 카드.
/// 여행이 하나도 없으면(`HomeViewState.isEmpty`) 앱 이름만 있는 앱바와 빈 상태 본문(`HomeEmptyContent`)을 그린다.
///
/// 목록은 `HomeViewModel` 이 읽는다. 처음 읽는 동안은 진행 표시를, 실패하면 다시 시도 버튼을 그린다.
/// 당겨서 새로고침하는 동안에는 목록을 그대로 둔다. 여행이 바뀌면(만들기·수정·삭제·나가기) 목록을 다시 읽는다.
///
/// "새 여행 만들기"와 카드는 `router`로 `TripRoute`를 push 한다. 오른쪽 위 프로필 버튼은 `onProfile` 을 부른다.
/// 탭은 App 이 가지므로 홈은 탭을 모른다. App 이 조립하며 마이 탭 전환으로 잇는다(`TabRootView`).
/// 초대는 링크(딥링크)로만 들어온다. 최종 시안에 초대코드 입력이 없어 홈에서 코드를 받지 않는다.
public struct HomeView: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다. 다시 그려지며 새로 받은 값은 버린다.
    /// - Parameter onProfile: 앱바 프로필 버튼을 누르면 부른다.
    public init(viewModel: HomeViewModel, router: any Routing, onProfile: @escaping @MainActor () -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.router = router
        self.onProfile = onProfile
    }

    @State private var viewModel: HomeViewModel
    private let router: any Routing
    private let onProfile: @MainActor () -> Void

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
                HomeContent(state: state, router: router, onProfile: onProfile) {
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
    let onProfile: @MainActor () -> Void
    let refresh: () async -> Void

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
                    .padding(.top, Layout.appBarTopPadding)
                header
                    .padding(.top, Layout.headerTopPadding)
                Button(String(localized: "새 여행 만들기", bundle: .module)) {
                    router.push(TripRoute.create)
                }
                .buttonStyle(.appPrimary(size: .large))
                .padding(.top, Layout.createButtonTopPadding)
                tripsSection
                    .padding(.top, Layout.sectionTopPadding)
            }
            .padding(.horizontal, Layout.horizontalPadding)
            .padding(.bottom, Layout.bottomPadding)
        }
        .refreshable { await refresh() }
    }

    private var appName: some View {
        Text(String(localized: "위디", bundle: .module))
            .appText(\.titleSmall, color: \.accentText)
            .accessibilityAddTraits(.isHeader)
    }

    private var appBar: some View {
        HStack {
            appName
            Spacer()
            Button(action: onProfile) {
                Image(.profile)
                    .appIcon(\.md)
                    .foregroundStyle(theme.colors.textPrimary)
            }
            .accessibilityLabel(String(localized: "프로필", bundle: .module))
        }
    }

    /// 인사 두 줄과 오른쪽 일러스트. 인사 아래 끝은 일러스트 아래 끝보다 조금 위에 온다(시안).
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

    /// "내 여행". 두 열 격자로 `HomeViewState.trips` 순서(출발일 빠른 순)대로 놓는다.
    private var tripsSection: some View {
        VStack(alignment: .leading, spacing: Layout.sectionTitleSpacing) {
            HStack(alignment: .firstTextBaseline) {
                Text(String(localized: "내 여행", bundle: .module))
                    .appText(\.headline, color: \.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: Layout.sortLabelMinimumSpacing)
                // 정렬을 바꾸는 버튼이 아니라 지금 순서를 알리는 라벨이다.
                Text(String(localized: "출발일 빠른 순", bundle: .module))
                    .appText(\.caption, color: \.textSecondary)
            }
            LazyVGrid(columns: gridColumns, alignment: .leading, spacing: Layout.cardRowSpacing) {
                ForEach(state.trips) { trip in
                    TripCard(trip: trip) { router.push(TripRoute.detail(id: trip.id)) }
                }
            }
        }
    }

    private var gridColumns: [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: Layout.cardColumnSpacing, alignment: .top),
            count: Layout.columnCount
        )
    }

    private enum Layout {
        static let horizontalPadding: CGFloat = 20
        static let appBarTopPadding: CGFloat = 17
        static let headerTopPadding: CGFloat = 26
        static let greetingBottomPadding: CGFloat = 9
        static let capWidth: CGFloat = 92
        static let capHeight: CGFloat = 90
        static let createButtonTopPadding: CGFloat = 20
        static let sectionTopPadding: CGFloat = 38
        static let sectionTitleSpacing: CGFloat = 16
        static let sortLabelMinimumSpacing: CGFloat = 8
        static let columnCount = 2
        static let cardColumnSpacing: CGFloat = 12
        static let cardRowSpacing: CGFloat = 24
        static let bottomPadding: CGFloat = 24
        /// 빈 상태 본문 위아래에 남기는 최소 간격.
        static let emptyMinimumGap: CGFloat = 24
    }
}

#Preview {
    NavigationStack {
        HomeContent(state: .sample, router: Router(), onProfile: {}) {}
    }
    .theme(.standard)
}

#Preview("빈 상태") {
    NavigationStack {
        HomeContent(state: .emptySample, router: Router(), onProfile: {}) {}
    }
    .theme(.standard)
}
