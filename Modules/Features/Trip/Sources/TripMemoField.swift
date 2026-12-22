//
//  TripMemoField.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 팝업의 메모 입력칸. 시안에서 두 줄 높이의 상자라 여러 줄 입력으로 둔다.
struct TripMemoField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    /// 입력이 잘못됐을 때 칸 아래에 보일 안내. `nil` 이면 정상이다.
    var errorMessage: String?

    @FocusState private var isFocused: Bool
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.metrics.spacing.sm) {
            Text(title)
                .appText(\.labelSmall, color: \.textPrimary)
            TextField(placeholder, text: $text, axis: .vertical)
                .lineLimit(Layout.minimumLines, reservesSpace: true)
                .padding(.vertical, Layout.verticalPadding)
                .appFieldContainer(state: errorMessage.map(AppFieldState.error) ?? .normal, isFocused: isFocused)
                .focused($isFocused)
                .accessibilityLabel(title)
            if let errorMessage {
                Text(errorMessage)
                    .appText(\.caption, color: \.danger)
            }
        }
    }

    private enum Layout {
        static let minimumLines = 2
        static let verticalPadding: CGFloat = 12
    }
}
