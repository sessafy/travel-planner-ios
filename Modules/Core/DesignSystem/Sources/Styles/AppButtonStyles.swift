//
//  AppButtonStyles.swift
//  DesignSystem
//

import SwiftUI

// MARK: - 공통 레이아웃

/// 버튼 크기 프리셋.
public enum AppButtonSize {
    case small
    case medium
    case large
    /// 확인 시트 하단에 나란히 놓이는 버튼. 가이드 Sheet Button(높이 54 · 모서리 14).
    case sheet

    /// 버튼의 최소 높이. 글자가 커지면 버튼이 이보다 커진다.
    ///
    /// 고정 높이로 두면 접근성 글자 크기에서 라벨이 잘린다.
    public func height(_ metrics: MetricTokens) -> CGFloat {
        switch self {
        case .small: max(metrics.minimumHitTarget - Layout.compactReduction, Layout.compactFloor)
        case .medium: metrics.minimumHitTarget
        case .large: Layout.largeHeight
        case .sheet: Layout.sheetHeight
        }
    }

    /// 버튼 모서리 반경. 시트 버튼만 가이드에서 한 단계 둥글다.
    public func cornerRadius(_ metrics: MetricTokens) -> CGFloat {
        switch self {
        case .small, .medium, .large: metrics.radius.md
        case .sheet: Layout.sheetCornerRadius
        }
    }

    private enum Layout {
        /// small 은 목록·툴바 안에서 쓰므로 기본 터치 영역보다 조금 낮춘다.
        static let compactReduction: CGFloat = 8
        /// 그래도 이 아래로는 내리지 않는다.
        static let compactFloor: CGFloat = 36
        /// 화면 하단 주요 CTA. 시안의 큰 버튼 높이다.
        static let largeHeight: CGFloat = 52
        /// Figma「1차 디자인 가이드」05 Sheet Button.
        static let sheetHeight: CGFloat = 54
        static let sheetCornerRadius: CGFloat = 14
    }

    public var fontKeyPath: KeyPath<TypographyTokens, FontToken> {
        switch self {
        case .small: \.bodySmall
        case .medium, .large, .sheet: \.label
        }
    }

    public func horizontalPadding(_ metrics: MetricTokens) -> CGFloat {
        switch self {
        case .small: metrics.spacing.md
        case .medium: metrics.spacing.lg
        case .large, .sheet: metrics.spacing.xl
        }
    }
}

// MARK: - Primary

/// 화면당 하나만 사용하는 주요 액션 버튼.
///
/// `ButtonStyle`은 `DynamicProperty`를 추적하지 않으므로
/// `@Environment` 사용을 위해 내부 `View`로 한 단계 감싼다.
///
/// - Important: 중첩 타입 이름을 `Body`로 지으면 `ButtonStyle.Body`
///   associatedtype의 witness로 추론되어 접근 수준 에러가 발생한다.
///   반드시 다른 이름을 사용한다.
public struct PrimaryButtonStyle: ButtonStyle {
    public init(
        size: AppButtonSize = .medium,
        isFullWidth: Bool = true
    ) {
        self.size = size
        self.isFullWidth = isFullWidth
    }

    public var size: AppButtonSize = .medium
    public var isFullWidth: Bool = true

    public func makeBody(configuration: Configuration) -> some View {
        PrimaryButtonContent(configuration: configuration, size: size, isFullWidth: isFullWidth)
    }
}

private struct PrimaryButtonContent: View {
    let configuration: ButtonStyleConfiguration
    let size: AppButtonSize
    let isFullWidth: Bool

    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let metrics = theme.metrics
        let shape = RoundedRectangle(cornerRadius: size.cornerRadius(metrics), style: .continuous)

        configuration.label
            .appText(size.fontKeyPath)
            .foregroundStyle(isEnabled ? theme.colors.onAccent : theme.colors.textDisabled)
            .padding(.horizontal, size.horizontalPadding(metrics))
            .frame(maxWidth: isFullWidth ? .infinity : nil)
            // 글자가 커져 두 줄이 되어도 위아래가 붙지 않도록 최소 여백을 둔다.
            .padding(.vertical, metrics.spacing.xs)
            .frame(minHeight: size.height(metrics))
            .background(backgroundColor(isPressed: configuration.isPressed), in: shape)
            .contentShape(shape)
            .animation(.app(metrics.duration.fast), value: configuration.isPressed)
    }

    private func backgroundColor(isPressed: Bool) -> Color {
        guard isEnabled else { return theme.colors.accentDisabled }
        return isPressed ? theme.colors.accentPressed : theme.colors.accent
    }
}

// MARK: - Secondary

/// 흰 배경에 테두리만 있는 보조 액션 버튼.
///
/// 기본 테두리는 시안의 컨트롤 테두리(`borderStrong`)다. "Apple로 시작하기"처럼
/// 진한 테두리가 필요하면 `border: \.textPrimary`를 넘긴다.
public struct SecondaryButtonStyle: ButtonStyle {
    public init(
        size: AppButtonSize = .medium,
        isFullWidth: Bool = true,
        border: KeyPath<ColorTokens, Color> = \.borderStrong
    ) {
        self.size = size
        self.isFullWidth = isFullWidth
        self.border = border
    }

    public var size: AppButtonSize = .medium
    public var isFullWidth: Bool = true
    public var border: KeyPath<ColorTokens, Color> = \.borderStrong

    public func makeBody(configuration: Configuration) -> some View {
        SecondaryButtonContent(configuration: configuration, size: size, isFullWidth: isFullWidth, border: border)
    }
}

private struct SecondaryButtonContent: View {
    let configuration: ButtonStyleConfiguration
    let size: AppButtonSize
    let isFullWidth: Bool
    let border: KeyPath<ColorTokens, Color>

    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let metrics = theme.metrics
        let shape = RoundedRectangle(cornerRadius: size.cornerRadius(metrics), style: .continuous)

        configuration.label
            .appText(size.fontKeyPath)
            .foregroundStyle(foregroundColor)
            .padding(.horizontal, size.horizontalPadding(metrics))
            .frame(maxWidth: isFullWidth ? .infinity : nil)
            // 글자가 커져 두 줄이 되어도 위아래가 붙지 않도록 최소 여백을 둔다.
            .padding(.vertical, metrics.spacing.xs)
            .frame(minHeight: size.height(metrics))
            .background(
                configuration.isPressed ? theme.colors.surfacePressed : theme.colors.surface,
                in: shape
            )
            .overlay {
                shape.strokeBorder(borderColor, lineWidth: metrics.border.regular)
            }
            .contentShape(shape)
            .animation(.app(metrics.duration.fast), value: configuration.isPressed)
    }

    private var foregroundColor: Color {
        isEnabled ? theme.colors.textPrimary : theme.colors.textDisabled
    }

    private var borderColor: Color {
        isEnabled ? theme.colors[keyPath: border] : theme.colors.separator
    }
}

// MARK: - Muted · Destructive (채움)

/// 회색 채움 버튼. 확인 시트의 "취소"·"닫기"처럼 주요 버튼 옆에 나란히 놓이는 보조 선택지.
///
/// 시안(86:1622, 86:1683)의 회색은 요약 카드(`surfaceMuted`)보다 한 단계 짙어 `surfacePressed`를 쓴다.
public struct MutedButtonStyle: ButtonStyle {
    public init(
        size: AppButtonSize = .sheet,
        isFullWidth: Bool = true
    ) {
        self.size = size
        self.isFullWidth = isFullWidth
    }

    public var size: AppButtonSize = .sheet
    public var isFullWidth: Bool = true

    public func makeBody(configuration: Configuration) -> some View {
        FilledButtonContent(
            configuration: configuration,
            size: size,
            isFullWidth: isFullWidth,
            fill: \.surfacePressed,
            foreground: \.textPrimary
        )
    }
}

/// 분홍 채움에 빨강 글자인 파괴 버튼. 시안 86:1683의 "삭제"다.
public struct DestructiveButtonStyle: ButtonStyle {
    public init(
        size: AppButtonSize = .sheet,
        isFullWidth: Bool = true
    ) {
        self.size = size
        self.isFullWidth = isFullWidth
    }

    public var size: AppButtonSize = .sheet
    public var isFullWidth: Bool = true

    public func makeBody(configuration: Configuration) -> some View {
        FilledButtonContent(
            configuration: configuration,
            size: size,
            isFullWidth: isFullWidth,
            fill: \.dangerSubtle,
            foreground: \.danger
        )
    }
}

/// 회색·파괴 채움 버튼의 공통 모양. 시안에 눌림 색이 없어 불투명도로 눌림을 표현한다.
private struct FilledButtonContent: View {
    let configuration: ButtonStyleConfiguration
    let size: AppButtonSize
    let isFullWidth: Bool
    let fill: KeyPath<ColorTokens, Color>
    let foreground: KeyPath<ColorTokens, Color>

    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let metrics = theme.metrics
        let shape = RoundedRectangle(cornerRadius: size.cornerRadius(metrics), style: .continuous)

        configuration.label
            .appText(size.fontKeyPath)
            .foregroundStyle(isEnabled ? theme.colors[keyPath: foreground] : theme.colors.textDisabled)
            .padding(.horizontal, size.horizontalPadding(metrics))
            .frame(maxWidth: isFullWidth ? .infinity : nil)
            // 글자가 커져 두 줄이 되어도 위아래가 붙지 않도록 최소 여백을 둔다.
            .padding(.vertical, metrics.spacing.xs)
            .frame(minHeight: size.height(metrics))
            .background(isEnabled ? theme.colors[keyPath: fill] : theme.colors.surfaceMuted, in: shape)
            .contentShape(shape)
            .opacity(configuration.isPressed ? StateOpacity.pressed : 1)
            .animation(.app(metrics.duration.fast), value: configuration.isPressed)
    }
}

// MARK: - Text(Plain)

/// 배경 없이 텍스트만 노출하는 3차 액션 버튼.
public struct TextButtonStyle: ButtonStyle {
    public init(
        role: Role = .normal
    ) {
        self.role = role
    }

    public enum Role {
        case normal
        case destructive
        /// 완료 화면 맨 아래 "나중에 하기"처럼 눈에 덜 띄는 회색 보조 링크(14 Regular, 08_2.4·21_5.6).
        case secondary
    }

    public var role: Role = .normal

    public func makeBody(configuration: Configuration) -> some View {
        TextButtonContent(configuration: configuration, role: role)
    }
}

private struct TextButtonContent: View {
    let configuration: ButtonStyleConfiguration
    let role: TextButtonStyle.Role

    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        configuration.label
            .appText(role == .secondary ? \.bodyMedium : \.label)
            .foregroundStyle(foregroundColor)
            .padding(.horizontal, theme.metrics.spacing.sm)
            .frame(minHeight: theme.metrics.minimumHitTarget)
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? StateOpacity.pressedText : 1)
            .animation(.app(theme.metrics.duration.instant), value: configuration.isPressed)
    }

    private var foregroundColor: Color {
        guard isEnabled else { return theme.colors.textDisabled }
        switch role {
        case .normal: return theme.colors.accentText
        case .destructive: return theme.colors.danger
        case .secondary: return theme.colors.textSecondary
        }
    }
}

// MARK: - Capsule

/// 내비 바 옆 "동행자 초대"처럼 작은 캡슐 외곽선 버튼.
public struct CapsuleButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        CapsuleButtonContent(configuration: configuration)
    }
}

private struct CapsuleButtonContent: View {
    let configuration: ButtonStyleConfiguration

    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let shape = Capsule(style: .continuous)

        configuration.label
            .appText(\.captionStrong)
            .foregroundStyle(isEnabled ? theme.colors.textPrimary : theme.colors.textDisabled)
            .padding(.horizontal, Layout.horizontalPadding)
            .frame(minHeight: Layout.height)
            .background(
                configuration.isPressed ? theme.colors.surfacePressed : theme.colors.surface,
                in: shape
            )
            .overlay {
                shape.strokeBorder(theme.colors.borderStrong, lineWidth: theme.metrics.border.regular)
            }
            .contentShape(shape)
            .animation(.app(theme.metrics.duration.fast), value: configuration.isPressed)
    }

    private enum Layout {
        /// 시안의 캡슐 높이. 칩(`AppChip`)과 같다.
        static let height: CGFloat = 34
        static let horizontalPadding: CGFloat = 13
    }
}

// MARK: - 편의 접근자

public extension ButtonStyle where Self == PrimaryButtonStyle {
    static var appPrimary: PrimaryButtonStyle {
        PrimaryButtonStyle()
    }

    static func appPrimary(size: AppButtonSize, isFullWidth: Bool = true) -> PrimaryButtonStyle {
        PrimaryButtonStyle(size: size, isFullWidth: isFullWidth)
    }
}

public extension ButtonStyle where Self == SecondaryButtonStyle {
    static var appSecondary: SecondaryButtonStyle {
        SecondaryButtonStyle()
    }

    static func appSecondary(
        size: AppButtonSize,
        isFullWidth: Bool = true,
        border: KeyPath<ColorTokens, Color> = \.borderStrong
    ) -> SecondaryButtonStyle {
        SecondaryButtonStyle(size: size, isFullWidth: isFullWidth, border: border)
    }
}

public extension ButtonStyle where Self == MutedButtonStyle {
    static var appMuted: MutedButtonStyle {
        MutedButtonStyle()
    }

    static func appMuted(size: AppButtonSize, isFullWidth: Bool = true) -> MutedButtonStyle {
        MutedButtonStyle(size: size, isFullWidth: isFullWidth)
    }
}

public extension ButtonStyle where Self == DestructiveButtonStyle {
    static var appDestructive: DestructiveButtonStyle {
        DestructiveButtonStyle()
    }

    static func appDestructive(size: AppButtonSize, isFullWidth: Bool = true) -> DestructiveButtonStyle {
        DestructiveButtonStyle(size: size, isFullWidth: isFullWidth)
    }
}

public extension ButtonStyle where Self == CapsuleButtonStyle {
    static var appCapsule: CapsuleButtonStyle {
        CapsuleButtonStyle()
    }
}

public extension ButtonStyle where Self == TextButtonStyle {
    static var appTextButton: TextButtonStyle {
        TextButtonStyle()
    }

    static func appTextButton(role: TextButtonStyle.Role) -> TextButtonStyle {
        TextButtonStyle(role: role)
    }
}
