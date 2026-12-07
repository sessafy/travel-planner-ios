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
/// "새 여행 만들기"와 카드·행은 `router`로 `TripRoute`를 push 한다. 초대코드 참여와 "전체 보기"는 아직 동작이 없다.
public struct HomeView: View {
    public init(state: HomeViewState, router: any Routing) {
        self.state = state
        self.router = router
    }

    private let state: HomeViewState
    private let router: any Routing

    @State private var inviteCode = ""
    @Environment(\.theme) private var theme

    public var body: some View {
        Group {
            if state.isEmpty {
                emptyBody
            } else {
                tripsBody
            }
        }
        .background(theme.colors.background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    /// 앱바는 위에 붙고 빈 상태 본문은 남는 높이의 가운데에 온다. 화면이 작으면 스크롤된다.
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
            .scrollBounceBehavior(.basedOnSize)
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
            Text(String(localized: "\(state.nickname) 님,\n이번엔 어디로 가요?", bundle: .module))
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
        HomeView(state: .sample, router: Router())
    }
    .theme(.standard)
}

#Preview("빈 상태") {
    NavigationStack {
        HomeView(state: .emptySample, router: Router())
    }
    .theme(.standard)
}
