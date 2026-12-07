//
//  AppSummaryCard.swift
//  DesignSystem
//

import SwiftUI

/// 확인 시트·완료 화면에서 대상을 요약해 보여 주는 회색 카드.
///
/// 시안 86:1622(이름·주소), 86:1683·86:1905(키-값 행)가 같은 모양을 쓴다.
/// 내용 배치는 호출부가 정하고, 카드는 배경·모서리·안쪽 여백만 책임진다.
public struct AppSummaryCard<Content: View>: View {
    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    private let content: Content

    @Environment(\.theme) private var theme

    public var body: some View {
        VStack(alignment: .leading, spacing: theme.metrics.spacing.sm) {
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, theme.metrics.spacing.lg)
        .padding(.vertical, SummaryCardLayout.verticalPadding)
        .background(
            theme.colors.surfaceMuted,
            in: RoundedRectangle(cornerRadius: theme.metrics.radius.md, style: .continuous)
        )
    }
}

/// `AppSummaryCard` 는 제네릭이라 안에 static 저장 프로퍼티를 둘 수 없어 밖에 둔다.
private enum SummaryCardLayout {
    /// 시안 카드의 위아래 여백. 4pt 그리드의 md(12)와 lg(16) 사이다.
    static let verticalPadding: CGFloat = 14
}
