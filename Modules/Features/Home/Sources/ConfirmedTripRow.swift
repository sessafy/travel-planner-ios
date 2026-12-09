//
//  ConfirmedTripRow.swift
//  Home
//

import DesignSystem
import SwiftUI

/// "확정된 여행" 한 줄. 확정(끝난 여행이면 "끝남") 태그, 제목·요약, 오른쪽 화살표.
struct ConfirmedTripRow: View {
    let trip: HomeConfirmedTrip
    let action: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        Button(action: action) {
            HStack(spacing: Layout.spacing) {
                AppTag(text: trip.isEnded
                    ? String(localized: "끝남", bundle: .module)
                    : String(localized: "확정", bundle: .module))
                VStack(alignment: .leading, spacing: Layout.summarySpacing) {
                    Text(trip.title)
                        .appText(\.bodyMediumStrong, color: \.textPrimary)
                    Text(trip.summary)
                        .appText(\.caption, color: \.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(.forward)
                    .appIcon(\.sm)
                    .foregroundStyle(theme.colors.textTertiary)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: Layout.height)
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(theme.colors.separator)
                    .frame(height: theme.metrics.border.regular)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private enum Layout {
        static let height: CGFloat = 64
        static let spacing: CGFloat = 12
        static let summarySpacing: CGFloat = 2
    }
}
