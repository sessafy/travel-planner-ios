//
//  TripDetailView.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI
import TripInterface

/// 여행 상세 화면. 헤더, 상단 탭(후보·반응 현황·일정), 탭별 내용과 하단 CTA.
///
/// 시트와 완료 화면은 `router` 로 띄운다. 더보기는 아직 동작이 없다.
public struct TripDetailView: View {
    public init(state: TripDetailViewState, router: any Routing) {
        self.state = state
        self.router = router
        _reactions = State(initialValue: state.candidates.reduce(into: [:]) { result, candidate in
            result[candidate.id] = candidate.myReaction
        })
        _selectedDayID = State(initialValue: state.scheduleDays.first?.id ?? "")
    }

    private let state: TripDetailViewState
    private let router: any Routing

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
                Button(String(localized: "동행자 초대", bundle: .module), action: presentInvite)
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
            TripCandidateList(
                candidates: state.candidates,
                reactions: $reactions,
                onDelete: { candidate in
                    router.present(
                        TripRoute.deleteCandidate(tripID: state.id, candidateID: candidate.id),
                        style: .sheet
                    )
                },
                isEditable: !isConfirmed
            )
        case .reactions:
            TripReactionSummaryView(state: state, onInvite: presentInvite)
        case .schedule:
            VStack(alignment: .leading, spacing: Layout.noticeSpacing) {
                if isConfirmed {
                    AppInlineNotice(
                        text: String(localized: "확정된 일정이에요. 수정하려면 확정을 취소해주세요", bundle: .module)
                    )
                }
                TripScheduleList(
                    days: state.scheduleDays,
                    selectedDayID: $selectedDayID,
                    isEditable: !isConfirmed,
                    onAddPlace: { day in
                        router.present(TripRoute.pickCandidates(tripID: state.id, dayID: day.id), style: .sheet)
                    }
                )
            }
        }
    }

    private var isConfirmed: Bool {
        state.status == .confirmed
    }

    @ViewBuilder
    private var cta: some View {
        if isConfirmed {
            confirmedCTA
        } else {
            collectingCTA
        }
    }

    /// 확정된 여행은 일정 탭에서만 공유·확정 취소를 보인다. 후보는 더 추가할 수 없다.
    @ViewBuilder
    private var confirmedCTA: some View {
        if tab == .schedule {
            HStack(spacing: theme.metrics.spacing.sm) {
                // 공유는 카카오 SDK 연동 때 붙인다.
                Button(String(localized: "일정 공유하기", bundle: .module)) {}
                    .buttonStyle(.appSecondary(size: .large))
                Button(String(localized: "확정 취소", bundle: .module)) {
                    router.present(TripRoute.cancelConfirmation(id: state.id), style: .sheet)
                }
                .buttonStyle(.appMuted(size: .large))
            }
            .padding(.horizontal, Layout.ctaHorizontalPadding)
            .padding(.vertical, Layout.ctaVerticalPadding)
            .background(theme.colors.background)
        }
    }

    @ViewBuilder
    private var collectingCTA: some View {
        let title: String? = switch tab {
        case .candidates: String(localized: "여행지 추가하기", bundle: .module)
        case .schedule: String(localized: "일정 확정하기", bundle: .module)
        case .reactions: nil
        }
        if let title {
            Button(title, action: ctaAction)
                .buttonStyle(.appPrimary(size: .large))
                .padding(.horizontal, Layout.ctaHorizontalPadding)
                .padding(.vertical, Layout.ctaVerticalPadding)
                .background(theme.colors.background)
        }
    }

    private func presentInvite() {
        router.present(TripRoute.invite(id: state.id, isNewlyCreated: false), style: .fullScreenCover)
    }

    private func ctaAction() {
        switch tab {
        case .candidates:
            router.present(TripRoute.addCandidate(tripID: state.id), style: .sheet)
        case .schedule:
            router.present(TripConfirmEligibility.route(for: state), style: .sheet)
        case .reactions:
            break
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
        static let noticeSpacing: CGFloat = 16
    }
}

#Preview {
    NavigationStack {
        TripDetailView(state: .sample, router: Router())
    }
    .theme(.standard)
}
