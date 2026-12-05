//
//  AppIllustrationPlaceholder.swift
//  DesignSystem
//

import SwiftUI

/// 일러스트가 들어갈 자리를 옅은 보라 사각형으로 표시한다.
///
/// 시안의 `IMG:*` 레이어 대부분이 아직 이미지 없이 단색 사각형이다. 크기는 호출부가 `frame`으로 정한다.
/// 장식이므로 VoiceOver 에서 숨긴다.
public struct AppIllustrationPlaceholder: View {
    public init() {}

    @Environment(\.theme) private var theme

    public var body: some View {
        RoundedRectangle(cornerRadius: theme.metrics.radius.md, style: .continuous)
            .fill(theme.colors.accentSubtle)
            .accessibilityHidden(true)
    }
}
