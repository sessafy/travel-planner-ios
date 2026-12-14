//
//  AppTag.swift
//  DesignSystem
//

import SwiftUI

/// 강조색 계열의 작은 읽기 전용 라벨.
///
/// `AppBadge`는 상태 색(성공·경고 등)을 옅은 캡슐 배경으로 보여 주고,
/// 이 타입은 시안의 카드 태그("확정", "의견 받는 중", "끝난 여행", 인원 배지)를 그린다. 모양과 글꼴이 달라 따로 둔다.
public struct AppTag: View {
    public init(
        text: String,
        style: Style = .outlined,
        shape: Shape = .rounded
    ) {
        self.text = text
        self.style = style
        self.shape = shape
    }

    public enum Style {
        /// 옅은 보라 테두리. "확정", 로그인 상단 태그.
        case outlined
        /// 진한 보라 테두리. "의견 받는 중".
        case outlinedStrong
        /// 보라 채움. 인원 배지, "의견 받는 중".
        case filled
        /// 회색 채움. "끝난 여행"처럼 더는 진행하지 않는 상태.
        case muted
    }

    public enum Shape {
        /// 모서리 6. 목록·카드 안 태그.
        case rounded
        /// 캡슐. 로그인 상단 태그처럼 단독으로 놓이는 태그.
        case capsule
    }

    public let text: String
    public var style: Style = .outlined
    public var shape: Shape = .rounded

    @Environment(\.theme) private var theme

    public var body: some View {
        Text(text)
            .appText(\.microStrong)
            .foregroundStyle(theme.colors[keyPath: foreground])
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, verticalPadding)
            .background {
                tagShape.fill(theme.colors[keyPath: background])
            }
            .overlay {
                if let border {
                    tagShape.strokeBorder(theme.colors[keyPath: border], lineWidth: theme.metrics.border.regular)
                }
            }
    }

    /// `RoundedRectangle`은 모서리 반경을 짧은 변의 절반으로 제한하므로 `radius.full`이면 캡슐이 된다.
    private var tagShape: RoundedRectangle {
        let radius = shape == .capsule ? theme.metrics.radius.full : theme.metrics.radius.xs
        return RoundedRectangle(cornerRadius: radius, style: .continuous)
    }

    private var foreground: KeyPath<ColorTokens, Color> {
        switch style {
        case .outlined, .outlinedStrong: \.accentText
        case .filled: \.onAccent
        case .muted: \.textSecondary
        }
    }

    private var background: KeyPath<ColorTokens, Color> {
        switch style {
        case .outlined, .outlinedStrong: \.surface
        case .filled: \.accentBadge
        case .muted: \.surfacePressed
        }
    }

    private var border: KeyPath<ColorTokens, Color>? {
        switch style {
        case .outlined: \.accent
        case .outlinedStrong: \.accentBorder
        case .filled, .muted: nil
        }
    }

    private var horizontalPadding: CGFloat {
        shape == .capsule ? Layout.capsuleHorizontalPadding : Layout.horizontalPadding
    }

    private var verticalPadding: CGFloat {
        switch (shape, style) {
        case (.capsule, _): Layout.capsuleVerticalPadding
        case (.rounded, .filled), (.rounded, .muted): Layout.filledVerticalPadding
        case (.rounded, _): Layout.verticalPadding
        }
    }

    private enum Layout {
        static let horizontalPadding: CGFloat = 8
        /// 테두리 태그 높이 22(글자 16 + 위아래 3).
        static let verticalPadding: CGFloat = 3
        /// 채움 배지 높이 20(글자 16 + 위아래 2).
        static let filledVerticalPadding: CGFloat = 2
        static let capsuleHorizontalPadding: CGFloat = 11
        /// 캡슐 태그 높이 26(글자 16 + 위아래 5).
        static let capsuleVerticalPadding: CGFloat = 5
    }
}
