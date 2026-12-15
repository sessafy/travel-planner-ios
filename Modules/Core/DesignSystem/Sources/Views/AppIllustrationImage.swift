//
//  AppIllustrationImage.swift
//  DesignSystem
//

import SwiftUI

/// 캐릭터 일러스트를 비율을 지켜 주어진 칸에 맞춰 그린다.
///
/// 크기는 호출부가 `frame`으로 정한다(`AppIllustrationPlaceholder`와 같다).
/// 장식이므로 VoiceOver 에서 숨긴다. 의미는 곁의 제목과 문장이 전한다.
public struct AppIllustrationImage: View {
    private let illustration: AppIllustration

    public init(_ illustration: AppIllustration) {
        self.illustration = illustration
    }

    public var body: some View {
        illustration.asset.swiftUIImage
            .resizable()
            .scaledToFit()
            .accessibilityHidden(true)
    }
}
