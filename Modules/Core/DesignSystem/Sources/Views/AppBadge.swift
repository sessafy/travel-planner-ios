//
//  AppBadge.swift
//  DesignSystem
//

import SwiftUI

// MARK: - Badge

/// 상태나 분류를 나타내는 읽기 전용 라벨.
public struct AppBadge: View {
    public init(
        text: String,
        style: Style = .neutral,
        icon: AppIcon? = nil
    ) {
        self.text = text
        self.style = style
        self.icon = icon
    }

    /// 배지 의미 구분. 색 조합을 역할 단위로 묶어 호출부가 색을 직접 고르지 않게 한다.
    public enum Style {
        case neutral
        case accent
        case success
        case warning
        case danger

        var foreground: KeyPath<ColorTokens, Color> {
            switch self {
            case .neutral: \.textSecondary
            case .accent: \.accentText
            case .success: \.success
            case .warning: \.warning
            case .danger: \.danger
            }
        }

        var background: KeyPath<ColorTokens, Color> {
            switch self {
            case .neutral: \.surfaceMuted
            case .accent: \.accentSubtle
            case .success: \.successSubtle
            case .warning: \.warningSubtle
            case .danger: \.dangerSubtle
            }
        }
    }

    public let text: String
    public var style: Style = .neutral
    public var icon: AppIcon?

    @Environment(\.theme) private var theme

    public var body: some View {
        HStack(spacing: theme.metrics.spacing.xs) {
            if let icon {
                Image(icon).appIcon(\.xs, weight: .semibold).accessibilityHidden(true)
            }
            Text(text)
                .appText(\.caption)
        }
        .foregroundStyle(theme.colors[keyPath: style.foreground])
        .padding(.horizontal, theme.metrics.spacing.sm)
        .padding(.vertical, theme.metrics.spacing.xs)
        .background(
            theme.colors[keyPath: style.background],
            in: Capsule(style: .continuous)
        )
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Chip

/// 선택 가능한 캡슐 칩. 반응(좋아요·별로)과 필터에 쓴다.
///
/// 선택되면 옅은 보라 배경·진한 보라 테두리에 굵은 글자, 아니면 흰 배경·회색 테두리에 보통 글자다.
public struct AppChip: View {
    public init(
        text: String,
        icon: AppIcon? = nil,
        isSelected: Bool,
        action: @escaping () -> Void
    ) {
        self.text = text
        self.icon = icon
        self.isSelected = isSelected
        self.action = action
    }

    public let text: String
    public var icon: AppIcon?
    public var isSelected: Bool
    public let action: () -> Void

    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    public var body: some View {
        Button(action: action) {
            HStack(spacing: theme.metrics.spacing.xs) {
                if let icon {
                    Image(icon).appIcon(\.xs, weight: .semibold).accessibilityHidden(true)
                }
                Text(text)
                    .appText(isSelected ? \.captionStrong : \.caption)
            }
        }
        .buttonStyle(ChipButtonStyle(isSelected: isSelected))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

private struct ChipButtonStyle: ButtonStyle {
    let isSelected: Bool

    func makeBody(configuration: Configuration) -> some View {
        ChipContent(configuration: configuration, isSelected: isSelected)
    }
}

private struct ChipContent: View {
    let configuration: ButtonStyleConfiguration
    let isSelected: Bool

    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        configuration.label
            .foregroundStyle(foregroundColor)
            .padding(.horizontal, Layout.horizontalPadding)
            .frame(minHeight: Layout.height)
            .background(backgroundColor, in: Capsule(style: .continuous))
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(borderColor, lineWidth: theme.metrics.border.regular)
            }
            .contentShape(Capsule(style: .continuous))
            .opacity(configuration.isPressed ? StateOpacity.pressed : 1)
            .animation(.app(theme.metrics.duration.fast), value: isSelected)
    }

    private var foregroundColor: Color {
        guard isEnabled else { return theme.colors.textDisabled }
        return isSelected ? theme.colors.accentText : theme.colors.textBody
    }

    private var backgroundColor: Color {
        guard isEnabled else { return theme.colors.surfaceMuted }
        return isSelected ? theme.colors.accentSelected : theme.colors.surface
    }

    private var borderColor: Color {
        guard isEnabled else { return theme.colors.separator }
        return isSelected ? theme.colors.accentBorder : theme.colors.borderStrong
    }

    private enum Layout {
        /// 시안의 칩 높이. 터치 영역 44보다 낮으므로 목록 행처럼 칩 주변에 여백을 둔다.
        static let height: CGFloat = 34
        static let horizontalPadding: CGFloat = 13
    }
}
