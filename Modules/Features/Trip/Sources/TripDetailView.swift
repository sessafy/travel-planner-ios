//
//  TripDetailView.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 여행 상세 화면. 헤더, 상단 탭(후보·반응 현황·일정), 탭별 내용과 하단 CTA.
///
/// 버튼 동작(초대, 더보기, 추가, 확정)은 아직 없다. 서버 연동 때 화면을 띄운 쪽에서 주입한다.
public struct TripDetailView: View {
    public init(state: TripDetailViewState) {
        self.state = state
        _reactions = State(initialValue: state.candidates.reduce(into: [:]) { result, candidate in
            result[candidate.id] = candidate.myReaction
        })
        _selectedDayID = State(initialValue: state.scheduleDays.first?.id ?? "")
    }

    private let state: TripDetailViewState

    @State private var tab = TripDetailTab.candidates
    // 탭 내용은 `switch` 로 갈아 끼워 탭을 바꿀 때마다 새로 만들어진다.
    // 화면 수명 동안 남아야 하는 선택은 여기 두고 바인딩으로 넘긴다.
    @State private var reactions: [TripCandidate.ID: TripReaction]
    @State private var selectedDayID: TripScheduleDay.ID
    @Environment(\.theme) private var theme

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                TripDetailHeader(state: state)
                    .padding(.top, Layout.headerTopPadding)
                    .padding(.horizontal, Layout.horizontalPadding)
                // 탭 밑줄은 화면 끝까지 닿는다(시안).
                AppUnderlineTabs(tabs: tabs, selection: $tab)
                    .padding(.top, Layout.tabsTopPadding)
                content
                    .padding(.top, Layout.contentTopPadding)
                    .padding(.horizontal, Layout.horizontalPadding)
            }
            .padding(.bottom, Layout.bottomPadding)
        }
        .background(theme.colors.background.ignoresSafeArea())
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button(String(localized: "동행자 초대", bundle: .module)) {}
                    .buttonStyle(.appCapsule)
                Button {} label: {
                    Image(.more)
                        .appIcon(\.md)
                        .foregroundStyle(theme.colors.textPrimary)
                }
                .accessibilityLabel(String(localized: "더보기", bundle: .module))
            }
        }
        .toolbarRole(.editor)
        .safeAreaInset(edge: .bottom) {
            cta
        }
    }

    private var tabs: [AppUnderlineTab<TripDetailTab>] {
        [
            AppUnderlineTab(
                value: .candidates,
                title: String(localized: "후보 \(state.candidates.count)", bundle: .module)
            ),
            AppUnderlineTab(value: .reactions, title: String(localized: "반응 현황", bundle: .module)),
            AppUnderlineTab(value: .schedule, title: String(localized: "일정", bundle: .module)),
        ]
    }

    @ViewBuilder
    private var content: some View {
        switch tab {
        case .candidates:
            TripCandidateList(candidates: state.candidates, reactions: $reactions)
        case .reactions:
            AppStatusView.empty(title: String(localized: "반응 현황은 준비 중이에요", bundle: .module))
                .frame(maxWidth: .infinity)
        case .schedule:
            TripScheduleList(days: state.scheduleDays, selectedDayID: $selectedDayID)
        }
    }

    @ViewBuilder
    private var cta: some View {
        let title: String? = switch tab {
        case .candidates: String(localized: "여행지 추가하기", bundle: .module)
        case .schedule: String(localized: "일정 확정하기", bundle: .module)
        case .reactions: nil
        }
        if let title {
            Button(title) {}
                .buttonStyle(.appPrimary(size: .large))
                .padding(.horizontal, Layout.ctaHorizontalPadding)
                .padding(.vertical, Layout.ctaVerticalPadding)
                .background(theme.colors.background)
        }
    }

    private enum Layout {
        static let horizontalPadding: CGFloat = 20
        static let headerTopPadding: CGFloat = 8
        static let tabsTopPadding: CGFloat = 20
        static let contentTopPadding: CGFloat = 18
        static let bottomPadding: CGFloat = 16
        static let ctaHorizontalPadding: CGFloat = 20
        static let ctaVerticalPadding: CGFloat = 8
    }
}

#Preview {
    NavigationStack {
        TripDetailView(state: .sample)
    }
    .theme(.standard)
}
