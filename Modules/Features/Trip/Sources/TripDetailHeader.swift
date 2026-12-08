//
//  TripDetailHeader.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 여행 상세 맨 위. 지역·기간 라벨과 진행 태그, 제목, 날짜·인원.
struct TripDetailHeader: View {
    let state: TripDetailViewState
    /// 셋째 줄. `nil`이면 `state.periodSummary`(날짜·인원)를 보인다.
    var subtitle: String?

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: Layout.lineSpacing) {
            HStack(spacing: theme.metrics.spacing.sm) {
                Text(state.regionSummary)
                    .appText(\.captionStrong, color: \.accentText)
                AppTag(text: state.status.title, style: .outlinedStrong)
            }
            Text(state.title)
                .appText(\.titleLarge, color: \.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(subtitle ?? state.periodSummary)
                .appText(\.bodySmall, color: \.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private enum Layout {
        static let lineSpacing: CGFloat = 4
    }
}
