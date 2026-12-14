//
//  TripReactionStatsCard.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 반응 완료(7.4)의 통계 카드. 좋아요·별로·멤버 응답 3칸(계획 D10).
///
/// `AppCompletionLayout` 의 content 로 들어가 두 벌 만들어질 수 있으므로 값만 받는다.
struct TripReactionStatsCard: View {
    let tally: TripReactionTally

    @Environment(\.theme) private var theme

    var body: some View {
        HStack(spacing: 0) {
            cell(
                title: String(localized: "좋아요", bundle: .module),
                value: "\(tally.likeCount)",
                color: \.accentText
            )
            separator
            cell(
                title: String(localized: "별로", bundle: .module),
                value: "\(tally.dislikeCount)",
                color: \.textPrimary
            )
            separator
            cell(
                title: String(localized: "멤버 응답", bundle: .module),
                value: memberResponse,
                color: \.textPrimary
            )
        }
        .padding(.vertical, Layout.verticalPadding)
        .frame(maxWidth: .infinity)
        .background(
            theme.colors.surface,
            in: RoundedRectangle(cornerRadius: theme.metrics.radius.md, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: theme.metrics.radius.md, style: .continuous)
                .strokeBorder(theme.colors.border, lineWidth: theme.metrics.border.regular)
        }
    }

    /// "응답/전체". 현황을 읽기 전이면 빈 칸 표시.
    private var memberResponse: String {
        guard let responded = tally.respondedMemberCount, let total = tally.memberCount else {
            return Placeholder.unknown
        }
        return String(localized: "\(responded)/\(total)", bundle: .module)
    }

    private func cell(title: String, value: String, color: KeyPath<ColorTokens, Color>) -> some View {
        VStack(spacing: Layout.cellSpacing) {
            Text(title)
                .appText(\.caption, color: \.textSecondary)
            Text(value)
                .appText(\.titleMedium, color: color)
        }
        .frame(maxWidth: .infinity)
        // "좋아요 3"처럼 칸 하나를 한 번에 읽는다.
        .accessibilityElement(children: .combine)
    }

    /// 칸 사이 세로선. `AppDivider` 는 가로선이라 같은 토큰으로 세로로 그린다.
    private var separator: some View {
        Rectangle()
            .fill(theme.colors.separator)
            .frame(width: theme.metrics.border.regular, height: Layout.separatorHeight)
            .accessibilityHidden(true)
    }

    private enum Layout {
        static let verticalPadding: CGFloat = 16
        static let cellSpacing: CGFloat = 4
        static let separatorHeight: CGFloat = 40
    }
}

private enum Placeholder {
    /// 아직 모르는 값.
    static let unknown = "–"
}
