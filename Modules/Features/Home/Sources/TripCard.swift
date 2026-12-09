//
//  TripCard.swift
//  Home
//

import DesignSystem
import SwiftUI

/// "계획 중인 여행" 카드. 테두리 상자 안에 일러스트(끝난 여행이면 "끝남" 태그), 아래에 제목과 요약.
///
/// 시안의 인원 배지("n/4명")는 목록 응답에 인원이 없어 뺐다.
struct TripCard: View {
    let trip: HomePlannedTrip
    let action: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                // 태그는 일러스트 위에 그린다(시안의 인원 배지 자리).
                ZStack(alignment: .topLeading) {
                    AppIllustrationPlaceholder()
                        .frame(width: Layout.illustrationWidth, height: Layout.illustrationHeight)
                        .padding(.top, Layout.illustrationTopPadding)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    if trip.isEnded {
                        AppTag(text: String(localized: "끝남", bundle: .module), style: .filled)
                            .padding(Layout.badgeInset)
                    }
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
