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

    @FocusState private var isFocused: Bool
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.metrics.spacing.sm) {
            Text(title)
                .appText(\.labelSmall, color: \.textPrimary)
            TextField(placeholder, text: $text, axis: .vertical)
                .lineLimit(Layout.minimumLines, reservesSpace: true)
                .padding(.vertical, Layout.verticalPadding)
                .appFieldContainer(isFocused: isFocused)
                .focused($isFocused)
                .accessibilityLabel(title)
        }
    }

    private enum Layout {
        static let minimumLines = 2
        static let verticalPadding: CGFloat = 12
    }
}
