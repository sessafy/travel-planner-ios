//
//  TripCard.swift
//  Home
//

import DesignSystem
import SwiftUI

/// "계획 중인 여행" 카드. 테두리 상자 안에 인원 배지와 일러스트, 아래에 제목과 요약.
struct TripCard: View {
    let trip: HomePlannedTrip
    let action: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                // 시안에서는 일러스트가 배지 끝("명")을 가린다. 의도는 배지가 보이는 것으로 보고 배지를 위에 그린다.
                ZStack(alignment: .topLeading) {
                    AppIllustrationPlaceholder()
                        .frame(width: Layout.illustrationWidth, height: Layout.illustrationHeight)
                        .padding(.top, Layout.illustrationTopPadding)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    AppTag(text: trip.memberSummary, style: .filled)
                        .padding(Layout.badgeInset)
                }
                .frame(height: Layout.boxHeight)
                .overlay(
                    RoundedRectangle(cornerRadius: Layout.boxCornerRadius, style: .continuous)
                        .strokeBorder(theme.colors.border, lineWidth: theme.metrics.border.regular)
                )

                Text(trip.title)
                    .appText(\.bodyMediumStrong, color: \.textPrimary)
                    .lineLimit(1)
                    .padding(.top, Layout.titleTopPadding)
                Text(trip.summary)
                    .appText(\.caption, color: \.textSecondary)
                    .lineLimit(1)
                    .padding(.top, Layout.summaryTopPadding)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private enum Layout {
        static let boxHeight: CGFloat = 120
        static let boxCornerRadius: CGFloat = 12
        static let badgeInset: CGFloat = 9
        static let illustrationWidth: CGFloat = 104
        static let illustrationHeight: CGFloat = 93
        static let illustrationTopPadding: CGFloat = 14
        static let titleTopPadding: CGFloat = 8
        static let summaryTopPadding: CGFloat = 2
    }
}
