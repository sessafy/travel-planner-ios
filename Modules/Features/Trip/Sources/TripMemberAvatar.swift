//
//  TripMemberAvatar.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 반응 현황의 원형 멤버 아바타(디자인 최종 4.1). 프로필 단색 원에 반응을 테두리 색으로 얹는다.
///
/// 좋아요는 보라 테두리, 별로는 빨강 테두리, 반응하지 않았으면 색 없이 회색 점선 원이다.
/// 응답 진행 줄의 큰 아바타는 반응 없이(`.plain`) 그린다. 장식이라 VoiceOver 에서 숨긴다.
struct TripMemberAvatar: View {
    enum Ring: Equatable {
        /// 테두리 없이 단색만.
        case plain
        case reaction(TripReaction)
        /// 아직 반응하지 않았다. 점선 원.
        case pending
    }

    let color: TripAvatarColor
    var ring = Ring.plain
    let diameter: CGFloat

    @Environment(\.theme) private var theme

    var body: some View {
        content
            .frame(width: diameter, height: diameter)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var content: some View {
        switch ring {
        case .plain:
            Circle()
                .fill(theme.colors[keyPath: color.colorToken])
        case let .reaction(reaction):
            Circle()
                .fill(theme.colors[keyPath: color.colorToken])
                .overlay {
                    Circle()
                        .strokeBorder(theme.colors[keyPath: Self.ringColor(for: reaction)], lineWidth: Layout.ringWidth)
                }
        case .pending:
            Self.pendingCircle(theme: theme)
        }
    }

    /// 반응 테두리 색. 범례도 같은 색을 쓴다.
    static func ringColor(for reaction: TripReaction) -> KeyPath<ColorTokens, Color> {
        switch reaction {
        case .like: \.accentBorder
        case .dislike: \.danger
        }
    }

    /// 미응답 점선 원. 범례도 같은 모양을 쓴다.
    static func pendingCircle(theme: Theme) -> some View {
        Circle()
            .strokeBorder(
                theme.colors.borderStrong,
                style: StrokeStyle(lineWidth: Layout.dashWidth, dash: Layout.dash)
            )
    }

    private enum Layout {
        static let ringWidth: CGFloat = 1.5
        static let dashWidth: CGFloat = 1
        static let dashLength: CGFloat = 2
        static let dash = [dashLength, dashLength]
    }
}
