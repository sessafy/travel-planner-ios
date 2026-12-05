//
//  AppUnderlineTextField.swift
//  DesignSystem
//

import SwiftUI

/// 테두리 없이 밑줄만 있는 텍스트 입력.
///
/// 포커스를 받으면 밑줄이 강조색(`accentBorder`)으로 바뀐다.
/// 상자형 입력은 `AppTextField`를 쓴다.
public struct AppUnderlineTextField: View {
    public init(
        label: String? = nil,
        text: Binding<String>,
        placeholder: String = ""
    ) {
        self.label = label
        _text = text
        self.placeholder = placeholder
    }

    public let label: String?
    @Binding public var text: String
    public let placeholder: String

    @Environment(\.theme) private var theme
    @FocusState private var isFocused: Bool

    public var body: some View {
        VStack(alignment: .leading, spacing: Layout.labelSpacing) {
            if let label {
                Text(label)
                    .appText(\.caption, color: \.textSecondary)
                    .accessibilityHidden(true)
            }
            TextField(
                label ?? placeholder,
                text: $text,
                prompt: Text(placeholder).foregroundStyle(theme.colors.textTertiary)
            )
            .appText(\.bodyLarge, color: \.textPrimary)
            .focused($isFocused)
            .padding(.vertical, Layout.verticalPadding)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(isFocused ? theme.colors.accentBorder : theme.colors.borderStrong)
                    .frame(height: theme.metrics.border.regular)
            }
            .animation(.app(theme.metrics.duration.fast), value: isFocused)
        }
    }

    private enum Layout {
        static let labelSpacing: CGFloat = 6
        /// 시안의 입력 상자 높이 41(글자 23 + 위아래 9).
        static let verticalPadding: CGFloat = 9
    }
}
