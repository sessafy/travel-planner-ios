//
//  AppUnderlineSelectField.swift
//  DesignSystem
//

import SwiftUI

/// 밑줄만 있는 선택형 입력. 누르면 피커를 띄우는 자리다.
///
/// 지역처럼 목록에서 고르는 값은 오른쪽에 펼침 화살표를, 날짜처럼 아이콘이 의미를 주는 값은
/// 왼쪽에 아이콘을 둔다.
public struct AppUnderlineSelectField: View {
    public init(
        label: String? = nil,
        value: String,
        leadingIcon: AppIcon? = nil,
        showsDisclosure: Bool = false,
        action: @escaping () -> Void
    ) {
        self.label = label
        self.value = value
        self.leadingIcon = leadingIcon
        self.showsDisclosure = showsDisclosure
        self.action = action
    }

    public let label: String?
    public let value: String
    public var leadingIcon: AppIcon?
    public var showsDisclosure: Bool
    public let action: () -> Void

    @Environment(\.theme) private var theme

    public var body: some View {
        VStack(alignment: .leading, spacing: Layout.labelSpacing) {
            if let label {
                Text(label)
                    .appText(\.caption, color: \.textSecondary)
                    .accessibilityHidden(true)
            }
            Button(action: action) {
                HStack(spacing: theme.metrics.spacing.sm) {
                    if let leadingIcon {
                        Image(leadingIcon)
                            .appIcon(\.sm, weight: .regular)
                            .foregroundStyle(theme.colors.textSecondary)
                            .accessibilityHidden(true)
                    }
                    Text(value)
                        .appText(\.bodyLarge, color: \.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if showsDisclosure {
                        Image(.expand)
                            .appIcon(\.sm, weight: .regular)
                            .foregroundStyle(theme.colors.textSecondary)
                            .accessibilityHidden(true)
                    }
                }
                .padding(.vertical, Layout.verticalPadding)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(theme.colors.borderStrong)
                        .frame(height: theme.metrics.border.regular)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(label.map { "\($0), \(value)" } ?? value)
        }
    }

    private enum Layout {
        static let labelSpacing: CGFloat = 6
        /// 시안의 선택 상자 높이 40(글자 23 + 위아래 8.5).
        static let verticalPadding: CGFloat = 8.5
    }
}
