//
//  AppBrandImage.swift
//  DesignSystem
//

import SwiftUI

/// SF Symbol로 대체할 수 없는 브랜드 이미지.
///
/// 에셋은 DesignSystem 번들에 있으므로 Tuist가 만든 접근자로만 읽는다.
/// 피처는 생성 파일의 이름(`DesignSystemAsset`)에 의존하지 않고 이 열거형만 쓴다.
/// DesignSystem 모듈 안(과 `@testable import` 한 테스트)에서는 Xcode 가 만든 internal `ImageResource`와
/// 이름이 겹쳐 `Image(.kakaoSymbol)`이 모호해진다. 그때는 `Image(AppBrandImage.kakaoSymbol)`로 쓴다.
public enum AppBrandImage: CaseIterable {
    /// 카카오 로그인 버튼의 말풍선 심볼.
    case kakaoSymbol

    var asset: DesignSystemImages {
        switch self {
        case .kakaoSymbol: DesignSystemAsset.kakaoSymbol
        }
    }
}

public extension Image {
    /// `Image(.kakaoSymbol)` 형태로 쓴다.
    init(_ brandImage: AppBrandImage) {
        self = brandImage.asset.swiftUIImage
    }
}
