//
//  TripReactionSummaryView.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 반응 현황 탭 내용(디자인 최종 4.1). 응답 진행(멤버 아바타), 여행지별 반응 필터와 목록.
///
/// 두 영역 사이는 화면 끝까지 닿는 회색 띠로 나눈다. 멤버 아바타 색은 프로필 단색이고,
/// 여행지별 반응의 아바타 테두리가 멤버별 반응(좋아요·별로·미응답)이다.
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
            sectionDivider
            reactions
        }
    }

    // MARK: 응답 진행

    private var respondedCount: Int {
        state.members.count { $0.hasResponded }
    }

    private var progress: some View {
        VStack(alignment: .leading, spacing: theme.metrics.spacing.lg) {
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Text(String(localized: "응답 진행", bundle: .module))
                    .appText(\.label, color: \.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text(respondedCount, format: .number)
                    .appText(\.captionStrong, color: \.accentText)
                Text(String(localized: "/ \(state.members.count)명", bundle: .module))
                    .appText(\.caption, color: \.textSecondary)
            }
            .accessibilityElement(children: .combine)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: Layout.memberSpacing) {
                    ForEach(state.members) { member in
                        memberCell(member)
                    }
                    if state.members.count < state.capacity {
                        inviteCell
                    }
                }
            }
            // 아바타 줄이 화면 끝까지 스크롤되도록 상세의 좌우 여백을 상쇄하고 안쪽 여백으로 다시 준다.
            .contentMargins(.horizontal, Layout.screenHorizontal, for: .scrollContent)
            .padding(.horizontal, -Layout.screenHorizontal)
        }
    }

    private func memberCell(_ member: TripMember) -> some View {
        VStack(spacing: theme.metrics.spacing.xs) {
            TripMemberAvatar(color: member.avatarColor, diameter: Layout.memberAvatar)
            Text(member.nickname)
                .appText(\.micro, color: \.textPrimary)
                .lineLimit(1)
            if member.hasResponded {
                Text(String(localized: "응답 완료", bundle: .module))
                    .appText(\.micro, color: \.accentText)
            } else {
                // 다시 알림을 보내는 API 가 아직 없어 모양만 그린다.
                Text(String(localized: "다시 보내기", bundle: .module))
                    .appText(\.micro, color: \.textBody)
                    .padding(.horizontal, Layout.resendHorizontalPadding)
                    .padding(.vertical, Layout.resendVerticalPadding)
                    .background(theme.colors.surfacePressed, in: Capsule())
            }
        }
        .frame(minWidth: Layout.memberAvatar)
        .accessibilityElement(children: .combine)
    }

    private var inviteCell: some View {
        Button(action: onInvite) {
            VStack(spacing: theme.metrics.spacing.xs) {
                TripMemberAvatar.pendingCircle(theme: theme)
                    .frame(width: Layout.memberAvatar, height: Layout.memberAvatar)
                    .overlay {
                        Image(.add)
                            .appIcon(\.sm)
                            .foregroundStyle(theme.colors.textTertiary)
                            .accessibilityHidden(true)
                    }
                Text(String(localized: "초대하기", bundle: .module))
                    .appText(\.micro, color: \.textSecondary)
            }
        }
        .buttonStyle(.plain)
    }

    /// 두 영역 사이 회색 띠. 화면 끝까지 닿는다.
    private var sectionDivider: some View {
        Rectangle()
            .fill(theme.colors.surfaceMuted)
            .frame(height: Layout.dividerHeight)
            .padding(.horizontal, -Layout.screenHorizontal)
            .accessibilityHidden(true)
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
                    TripReactionRow(candidate: candidate, members: state.members)
                }
            }
        }
    }

    /// 범례. 아바타 테두리와 같은 모양의 작은 원.
    private var legend: some View {
        HStack(spacing: theme.metrics.spacing.sm) {
            legendItem(String(localized: "좋아요", bundle: .module)) {
                Circle().strokeBorder(
                    theme.colors[keyPath: TripMemberAvatar.ringColor(for: .like)],
                    lineWidth: Layout.legendRing
                )
            }
            legendItem(String(localized: "별로", bundle: .module)) {
                Circle().strokeBorder(
                    theme.colors[keyPath: TripMemberAvatar.ringColor(for: .dislike)],
                    lineWidth: Layout.legendRing
                )
            }
            legendItem(String(localized: "미응답", bundle: .module)) {
                TripMemberAvatar.pendingCircle(theme: theme)
            }
        }
    }

    private func legendItem(_ title: String, @ViewBuilder mark: () -> some View) -> some View {
        HStack(spacing: theme.metrics.spacing.xs) {
            mark()
                .frame(width: Layout.legendDot, height: Layout.legendDot)
                .accessibilityHidden(true)
            Text(title)
                .appText(\.micro, color: \.textSecondary)
        }
    }

    private func count(of category: TripReactionCategory) -> Int {
        TripReactionCategory.candidates(state.candidates, matching: category).count
    }

    private var filteredCandidates: [TripCandidate] {
        TripReactionCategory.candidates(state.candidates, matching: filter)
    }

    private enum Layout {
        static let sectionSpacing: CGFloat = 20
        static let memberSpacing: CGFloat = 16
        /// 시안 4.1: 응답 진행 아바타 지름.
        static let memberAvatar: CGFloat = 44
        static let resendHorizontalPadding: CGFloat = 8
        static let resendVerticalPadding: CGFloat = 3
        static let dividerHeight: CGFloat = 8
        static let legendDot: CGFloat = 10
        static let legendRing: CGFloat = 1.5
        /// `TripDetailView` 의 좌우 여백과 같다.
        static let screenHorizontal: CGFloat = 20
    }
}
