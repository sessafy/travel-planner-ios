//
//  AppInlineNotice.swift
//  DesignSystem
//

import SwiftUI

/// 목록 위에 붙는 옅은 보라 안내 띠. 닫기 버튼과 종류 아이콘이 없다는 점이 `AppBanner`와 다르다.
///
/// 확정된 일정(디자인 최종 5.7, 자물쇠 아이콘)과 읽기 전용 일정(7.7)의 "확정된 일정이에요…" 문구에 쓴다.
public struct AppInlineNotice: View {
    /// - Parameter icon: 문구 앞에 붙일 아이콘. 장식이라 VoiceOver 에서 숨긴다.
    public init(text: String, icon: AppIcon? = nil) {
        self.text = text
        self.icon = icon
    }

    public let text: String
    public let icon: AppIcon?

    @Environment(\.theme) private var theme

    public var body: some View {
        HStack(spacing: theme.metrics.spacing.xs) {
            if let icon {
                Image(icon)
                    .appIcon(\.xs)
                    .foregroundStyle(theme.colors.accentText)
                    .accessibilityHidden(true)
            }
            Text(text)
                .appText(\.caption, color: \.accentText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, theme.metrics.spacing.md)
        .padding(.vertical, theme.metrics.spacing.sm)
        .background(
            theme.colors.accentSubtle,
            in: RoundedRectangle(cornerRadius: theme.metrics.radius.sm, style: .continuous)
        )
    }
}
