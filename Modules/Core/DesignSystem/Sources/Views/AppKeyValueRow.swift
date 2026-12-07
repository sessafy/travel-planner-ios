//
//  AppKeyValueRow.swift
//  DesignSystem
//

import SwiftUI

/// 왼쪽에 항목 이름, 오른쪽에 굵은 값을 두는 한 줄. `AppSummaryCard` 안에서 쓴다.
///
/// 항목 이름은 `textSecondary`가 아니라 `textBody`다. 회색 카드(`surfaceMuted`) 위에서
/// `textSecondary`는 대비가 약 4.3:1로 본문 기준(4.5:1)에 못 미친다.
///
/// 접근성 글자 크기에서는 한 줄에 다 들어가지 않으므로 세로로 쌓는다.
public struct AppKeyValueRow: View {
    public init(title: String, value: String) {
        self.title = title
        self.value = value
    }

    public let title: String
    public let value: String

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    public var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: theme.metrics.spacing.xxs))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: theme.metrics.spacing.sm))

        layout {
            Text(title)
                .appText(\.bodySmall)
                .foregroundStyle(theme.colors.textBody)
            if !dynamicTypeSize.isAccessibilitySize {
                Spacer(minLength: 0)
            }
            Text(value)
                .appText(\.bodyMediumStrong)
                .foregroundStyle(theme.colors.textPrimary)
        }
        .accessibilityElement(children: .combine)
    }
}
