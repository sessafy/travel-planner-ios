//
//  TripReactionCard.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 후보 카드 반응(7.2)의 카드 한 장. 일러스트, 장소명, 주소, 메모, 제안자.
struct TripReactionCard: View {
    let candidate: TripCandidate

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: Layout.spacing) {
            AppIllustrationImage(.curious)
                .frame(width: Layout.illustrationWidth, height: Layout.illustrationHeight)
            VStack(spacing: Layout.nameSpacing) {
                Text(candidate.name)
                    .appText(\.titleSmall, color: \.textPrimary)
                if let address = candidate.address {
                    Text(address)
                        .appText(\.bodySmall, color: \.textSecondary)
                }
            }
            if let memo = candidate.memo {
                Text(memo)
                    .appText(\.bodySmall, color: \.textBody)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, Layout.memoHorizontalPadding)
                    .padding(.vertical, Layout.memoVerticalPadding)
                    .background(
                        theme.colors.accentSubtle,
                        in: RoundedRectangle(cornerRadius: theme.metrics.radius.sm, style: .continuous)
                    )
            }
            Text(String(localized: "\(candidate.displayProposer) 님이 제안", bundle: .module))
                .appText(\.caption, color: \.textSecondary)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(theme.metrics.spacing.lg)
        .frame(maxWidth: .infinity)
        .background(
            theme.colors.surface,
            in: RoundedRectangle(cornerRadius: theme.metrics.radius.lg, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: theme.metrics.radius.lg, style: .continuous)
                .strokeBorder(theme.colors.border, lineWidth: theme.metrics.border.regular)
        }
        .accessibilityElement(children: .combine)
    }

    private enum Layout {
        static let spacing: CGFloat = 12
        static let nameSpacing: CGFloat = 4
        static let illustrationWidth: CGFloat = 150
        static let illustrationHeight: CGFloat = 134
        static let memoHorizontalPadding: CGFloat = 12
        static let memoVerticalPadding: CGFloat = 10
    }
}
