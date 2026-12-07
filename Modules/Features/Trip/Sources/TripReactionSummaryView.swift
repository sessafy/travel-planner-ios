//
//  TripReactionSummaryView.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 반응 현황 탭 내용(시안 86:1746). 응답 진행, 멤버 행, 여행지별 반응 필터와 목록.
///
/// 캡처를 받지 못한 화면이라 구조는 노드 텍스트를 따르고, 반응 막대는 단순 비율 막대로 그린다.
struct TripReactionSummaryView: View {
    let state: TripDetailViewState
    /// "초대하기". 탭 내용은 라우터를 모르므로 상세가 화면을 띄운다.
    let onInvite: () -> Void

    /// `nil` 이면 전체.
    @State private var filter: TripReactionCategory?
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
            progress
            reactions
        }
    }

    // MARK: 응답 진행

    private var respondedCount: Int {
        state.members.count { $0.hasResponded }
    }

    private var progress: some View {
        VStack(alignment: .leading, spacing: theme.metrics.spacing.sm) {
            HStack(alignment: .firstTextBaseline, spacing: theme.metrics.spacing.xs) {
                Text(String(localized: "응답 진행", bundle: .module))
                    .appText(\.label, color: \.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text(respondedCount, format: .number)
                    .appText(\.titleSmall, color: \.accentText)
                Text(String(localized: "/ \(state.members.count)명", bundle: .module))
                    .appText(\.bodySmall, color: \.textSecondary)
            }
            .accessibilityElement(children: .combine)

            VStack(spacing: 0) {
                ForEach(state.members) { member in
                    memberRow(member)
                }
            }

            Button(String(localized: "초대하기", bundle: .module), action: onInvite)
                .buttonStyle(.appTextButton)
        }
    }

    private func memberRow(_ member: TripMember) -> some View {
        HStack {
            Text(member.nickname)
                .appText(\.bodyMedium, color: \.textPrimary)
            Spacer(minLength: theme.metrics.spacing.sm)
            if member.hasResponded {
                Text(String(localized: "응답 완료", bundle: .module))
                    .appText(\.caption, color: \.textSecondary)
            } else {
                // 알림 보내기는 서버 연동 때 붙인다.
                Button(String(localized: "다시 보내기", bundle: .module)) {}
                    .buttonStyle(.appCapsule)
            }
        }
        .frame(minHeight: theme.metrics.minimumHitTarget)
    }

    // MARK: 여행지별 반응

    private var reactions: some View {
        VStack(alignment: .leading, spacing: theme.metrics.spacing.md) {
            HStack(alignment: .firstTextBaseline) {
                Text(String(localized: "여행지별 반응", bundle: .module))
                    .appText(\.label, color: \.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: theme.metrics.spacing.sm)
                legend
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: theme.metrics.spacing.sm) {
                    AppChip(
                        text: String(localized: "전체 \(state.candidates.count)", bundle: .module),
                        isSelected: filter == nil
                    ) { filter = nil }
                    ForEach(TripReactionCategory.allCases, id: \.self) { category in
                        AppChip(
                            text: String(localized: "\(category.title) \(count(of: category))", bundle: .module),
                            isSelected: filter == category
                        ) { filter = category }
                    }
                }
            }
            // 칩이 화면 끝까지 스크롤되도록 상세의 좌우 여백을 상쇄하고 안쪽 여백으로 다시 준다.
            .contentMargins(.horizontal, Layout.screenHorizontal, for: .scrollContent)
            .padding(.horizontal, -Layout.screenHorizontal)

            VStack(spacing: 0) {
                ForEach(filteredCandidates) { candidate in
                    TripReactionRow(candidate: candidate, memberCount: state.members.count)
                }
            }
        }
    }

    private var legend: some View {
        HStack(spacing: theme.metrics.spacing.sm) {
            legendItem(String(localized: "좋아요", bundle: .module), color: TripReactionRow.likeColor)
            legendItem(String(localized: "별로", bundle: .module), color: TripReactionRow.dislikeColor)
            legendItem(String(localized: "미응답", bundle: .module), color: TripReactionRow.pendingColor)
        }
    }

    private func legendItem(_ title: String, color: KeyPath<ColorTokens, Color>) -> some View {
        HStack(spacing: theme.metrics.spacing.xs) {
            Circle()
                .fill(theme.colors[keyPath: color])
                .frame(width: Layout.legendDot, height: Layout.legendDot)
                .accessibilityHidden(true)
            Text(title)
                .appText(\.micro, color: \.textSecondary)
        }
    }

    private func count(of category: TripReactionCategory) -> Int {
        TripReactionCategory.candidates(state.candidates, matching: category, memberCount: state.members.count).count
    }

    private var filteredCandidates: [TripCandidate] {
        TripReactionCategory.candidates(state.candidates, matching: filter, memberCount: state.members.count)
    }

    private enum Layout {
        static let sectionSpacing: CGFloat = 28
        static let legendDot: CGFloat = 6
        /// `TripDetailView` 의 좌우 여백과 같다.
        static let screenHorizontal: CGFloat = 20
    }
}
