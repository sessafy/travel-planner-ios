//
//  TripReactionRow.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 반응 현황의 후보 한 줄. 이름·날짜, 주소, 반응 비율 막대, 좋아요·별로 수.
struct TripReactionRow: View {
    let candidate: TripCandidate
    let memberCount: Int

    /// 막대와 범례가 같은 색을 쓴다. 수치는 글자로도 보여 주므로 색은 장식이다.
    static let likeColor: KeyPath<ColorTokens, Color> = \.accent
    static let dislikeColor: KeyPath<ColorTokens, Color> = \.textTertiary
    static let pendingColor: KeyPath<ColorTokens, Color> = \.surfacePressed

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.metrics.spacing.xs) {
            HStack(alignment: .firstTextBaseline) {
                Text(candidate.name)
                    .appText(\.label, color: \.textPrimary)
                Spacer(minLength: theme.metrics.spacing.sm)
                if let dayText = TripCandidateDayText.text(for: candidate.scheduledDays) {
                    Text(dayText)
                        .appText(\.micro, color: \.accentText)
                }
            }
            if let address = candidate.address {
                Text(address)
                    .appText(\.caption, color: \.textSecondary)
            }
            bar
                .padding(.top, theme.metrics.spacing.xs)
            Text(String(
                localized: "좋아요 \(candidate.likeCount) · 별로 \(candidate.dislikeCount)",
                bundle: .module
            ))
            .appText(\.caption, color: \.textBody)
        }
        .padding(.vertical, Layout.verticalPadding)
        .accessibilityElement(children: .combine)
    }

    /// 멤버 수를 전체 폭으로 보고 좋아요·별로·미응답 비율로 나눈다.
    private var bar: some View {
        let total = max(memberCount, candidate.likeCount + candidate.dislikeCount, 1)
        let pending = max(total - candidate.likeCount - candidate.dislikeCount, 0)

        return GeometryReader { proxy in
            HStack(spacing: 0) {
                segment(Self.likeColor, count: candidate.likeCount, total: total, width: proxy.size.width)
                segment(Self.dislikeColor, count: candidate.dislikeCount, total: total, width: proxy.size.width)
                segment(Self.pendingColor, count: pending, total: total, width: proxy.size.width)
            }
        }
        .frame(height: Layout.barHeight)
        .clipShape(Capsule(style: .continuous))
        .accessibilityHidden(true)
    }

    private func segment(
        _ color: KeyPath<ColorTokens, Color>,
        count: Int,
        total: Int,
        width: CGFloat
    ) -> some View {
        Rectangle()
            .fill(theme.colors[keyPath: color])
            .frame(width: width * CGFloat(count) / CGFloat(total))
    }

    private enum Layout {
        static let verticalPadding: CGFloat = 12
        static let barHeight: CGFloat = 6
    }
}
