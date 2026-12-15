//
//  TripPopupHeader.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 가운데 팝업 맨 위. 제목과 오른쪽 닫기(X), 그 아래 설명 한 줄(시안 3.2·3.4·3.5·5.3·5.8).
///
/// 닫기가 없는 확인 팝업은 `AppConfirmPopupLayout` 의 제목을 그대로 쓴다.
struct TripPopupHeader: View {
    let title: String
    var message: String?
    let onClose: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.metrics.spacing.sm) {
            HStack(alignment: .top, spacing: theme.metrics.spacing.sm) {
                Text(title)
                    .appText(\.titleMedium, color: \.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button(action: onClose) {
                    Image(.close)
                        .appIcon(\.md)
                        .foregroundStyle(theme.colors.textPrimary)
                        .frame(width: Layout.closeSize, height: Layout.closeSize)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.top, Layout.closeTopOffset)
                .accessibilityLabel(String(localized: "닫기", bundle: .module))
            }
            if let message {
                Text(message)
                    .appText(\.bodyRelaxed, color: \.textSecondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private enum Layout {
        /// 아이콘은 작지만 누르는 영역은 넉넉히 둔다. 제목 줄 높이를 넘지 않게 위로 당긴다.
        static let closeSize: CGFloat = 32
        static let closeTopOffset: CGFloat = -4
    }
}
