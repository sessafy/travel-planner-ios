//
//  AppInlineNotice.swift
//  DesignSystem
//

import SwiftUI

/// 목록 위에 붙는 옅은 보라 안내 띠. 닫기 버튼과 종류 아이콘이 없다는 점이 `AppBanner`와 다르다.
///
/// 확정된 일정(5.5)과 읽기 전용 일정(7.5)의 "확정된 일정이에요…" 문구에 쓴다.
public struct AppInlineNotice: View {
    public init(text: String) {
        self.text = text
    }

    public let text: String

    @Environment(\.theme) private var theme

    public var body: some View {
        Text(text)
            .appText(\.caption, color: \.accentText)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, theme.metrics.spacing.md)
            .padding(.vertical, theme.metrics.spacing.sm)
            .background(
                theme.colors.accentSubtle,
                in: RoundedRectangle(cornerRadius: theme.metrics.radius.sm, style: .continuous)
            )
    }
}
