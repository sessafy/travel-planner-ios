//
//  AppBrandImage.swift
//  DesignSystem
//

import SwiftUI

/// SF Symbol로 대체할 수 없는 브랜드 이미지.
///
/// 각 사가 배포한 공식 로고다. 모양·비율·색을 바꾸거나 다시 그리지 않는다.
/// 에셋은 DesignSystem 번들에 있으므로 Tuist가 만든 접근자로만 읽는다.
/// 피처는 생성 파일의 이름(`DesignSystemAsset`)에 의존하지 않고 이 열거형만 쓴다.
/// DesignSystem 모듈 안(과 `@testable import` 한 테스트)에서는 Xcode 가 만든 internal `ImageResource`와
/// 이름이 겹쳐 `Image(.kakaoSymbol)`이 모호해진다. 그때는 `Image(AppBrandImage.kakaoSymbol)`로 쓴다.
public enum AppBrandImage: CaseIterable {
    /// 카카오 말풍선 심볼. 출처: 카카오디벨로퍼스 디자인 리소스의 카카오 로그인 버튼(SVG).
    case kakaoSymbol
    /// 네이버 로그인 버튼의 흰 로고. 출처: 네이버 로그인 iOS SDK 샘플의 `naverLoginButtonImage`.
    case naverSymbol
    /// 글자와 함께 쓰는 Apple 로그인 로고(검정, Medium). 출처: Apple Design Resources.
    /// 여백과 흰 배경이 파일에 들어 있다. 자르거나 여백을 더하지 말고 버튼 높이에 맞춰 쓴다.
    case appleSignInLogo

    var asset: DesignSystemImages {
        switch self {
        case .kakaoSymbol: DesignSystemAsset.kakaoSymbol
        case .naverSymbol: DesignSystemAsset.naverSymbol
        case .appleSignInLogo: DesignSystemAsset.appleSignInLogo
        }
    }
}

public extension Image {
    /// `Image(.kakaoSymbol)` 형태로 쓴다.
    init(_ brandImage: AppBrandImage) {
        self = brandImage.asset.swiftUIImage
    }
}
