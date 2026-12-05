//
//  TypographyTokens.swift
//  DesignSystem
//

import SwiftUI
import UIKit

// MARK: - 폰트 토큰

/// 하나의 텍스트 스타일을 서술하는 값 타입.
///
/// `textStyle`은 Dynamic Type 스케일링의 기준이 되며,
/// `lineHeight`는 디자인 시안의 행간(px)을 그대로 옮겨 적기 위한 값이다.
public struct FontToken: Hashable {
    public var size: CGFloat
    public var weight: Font.Weight
    /// Dynamic Type 스케일 기준. 접근성 설정에 따라 `size`가 이 스타일 비율로 확대된다.
    public var textStyle: Font.TextStyle
    /// 시안상의 행간. `size`와 같으면 추가 행간 없이 렌더링된다.
    public var lineHeight: CGFloat
    public var tracking: CGFloat = 0
    public var design: Font.Design = .default

    /// - Parameter lineHeightMultiple: 글자 크기 대비 행간 배수. 시안의 행간(px)이 아니라 비율로 받는다.
    public init(
        size: CGFloat,
        weight: Font.Weight,
        textStyle: Font.TextStyle,
        lineHeightMultiple: CGFloat = 1.4,
        tracking: CGFloat = 0,
        design: Font.Design = .default
    ) {
        self.size = size
        self.weight = weight
        self.textStyle = textStyle
        lineHeight = (size * lineHeightMultiple).rounded()
        self.tracking = tracking
        self.design = design
    }
}

// MARK: - 폰트 공급자

/// 실제 `Font` 인스턴스를 만드는 책임을 분리한다.
///
/// 시스템 폰트 → 커스텀 폰트 전환 시 토큰 정의는 그대로 두고
/// 구현체만 교체하면 된다.
public protocol FontProviding {
    func font(size: CGFloat, weight: Font.Weight, design: Font.Design) -> Font

    /// 글꼴이 행간 설정 없이 차지하는 한 줄 높이(ascender + descender + leading).
    ///
    /// 시안의 행간에서 이 값을 빼야 추가 행간(`lineSpacing`)이 나온다. 글자 크기를 빼면 글꼴마다
    /// 기본 행간이 달라 결과가 어긋난다(Noto Sans KR 은 글자 크기의 약 1.45배라 행간이 두 번 더해진다).
    func lineHeight(size: CGFloat, weight: Font.Weight) -> CGFloat
}

public extension FontProviding {
    /// 시스템 폰트 기준 한 줄 높이. 커스텀 폰트 공급자는 자기 글꼴로 다시 구현한다.
    func lineHeight(size: CGFloat, weight: Font.Weight) -> CGFloat {
        UIFont.systemFont(ofSize: size, weight: weight.uiFontWeight).lineHeight
    }
}

/// San Francisco 기본 구현.
public struct SystemFontProvider: FontProviding {
    public init() {}
    public func font(size: CGFloat, weight: Font.Weight, design: Font.Design) -> Font {
        .system(size: size, weight: weight, design: design)
    }
}

/// 커스텀 폰트 구현.
///
/// 굵기별 PostScript 이름을 클로저로 주입받아 하드코딩된 문자열이
/// 뷰 코드로 새어 나가지 않게 한다.
///
/// 한 줄 높이 캐시가 인스턴스마다 하나씩 있다. 앱 수명 동안 한 번 만들어 테마에 고정한다
/// (`TypographyTokens.standard` 처럼 `static let`). 계산 프로퍼티나 환경 기본값에서 매번 새로 만들면
/// 캐시가 늘 비어 행 높이를 매번 다시 구한다.
public struct CustomFontProvider: FontProviding {
    public init(
        postScriptName: @escaping (Font.Weight) -> String
    ) {
        self.postScriptName = postScriptName
    }

    /// 예: `{ weight in weight >= .semibold ? "Pretendard-SemiBold" : "Pretendard-Regular" }`
    public let postScriptName: (Font.Weight) -> String

    private let lineHeights = FontLineHeightCache()

    public func font(size: CGFloat, weight: Font.Weight, design _: Font.Design) -> Font {
        // 스케일링은 상위 ScaledMetric에서 이미 적용되므로 fixedSize로 생성한다.
        .custom(postScriptName(weight), fixedSize: size)
    }

    public func lineHeight(size: CGFloat, weight: Font.Weight) -> CGFloat {
        let name = postScriptName(weight)
        // 등록 전이면 `Font.custom`도 시스템 폰트로 그려지므로 시스템 기준으로 맞춘다.
        // 이 경우는 캐시하지 않는다. 등록 뒤에는 번들 글꼴 값을 써야 한다.
        guard let lineHeight = lineHeights.lineHeight(name: name, size: size, compute: {
            UIFont(name: name, size: size)?.lineHeight
        }) else {
            return UIFont.systemFont(ofSize: size, weight: weight.uiFontWeight).lineHeight
        }
        return lineHeight
    }
}

private extension Font.Weight {
    /// 시스템 폰트 행 높이를 구하기 위한 변환. 정의되지 않은 값은 보통 굵기로 본다.
    var uiFontWeight: UIFont.Weight {
        switch self {
        case .ultraLight: .ultraLight
        case .thin: .thin
        case .light: .light
        case .medium: .medium
        case .semibold: .semibold
        case .bold: .bold
        case .heavy: .heavy
        case .black: .black
        default: .regular
        }
    }
}

// MARK: - 타이포그래피 스케일

public struct TypographyTokens {
    public init(
        display: FontToken,
        titleLarge: FontToken,
        titleMedium: FontToken,
        titleSmall: FontToken,
        headline: FontToken,
        bodyLarge: FontToken,
        bodyMediumStrong: FontToken,
        bodyMedium: FontToken,
        bodySmall: FontToken,
        label: FontToken,
        captionStrong: FontToken,
        caption: FontToken,
        microStrong: FontToken,
        micro: FontToken,
        provider: any FontProviding
    ) {
        self.display = display
        self.titleLarge = titleLarge
        self.titleMedium = titleMedium
        self.titleSmall = titleSmall
        self.headline = headline
        self.bodyLarge = bodyLarge
        self.bodyMediumStrong = bodyMediumStrong
        self.bodyMedium = bodyMedium
        self.bodySmall = bodySmall
        self.label = label
        self.captionStrong = captionStrong
        self.caption = caption
        self.microStrong = microStrong
        self.micro = micro
        self.provider = provider
    }

    /// 로그인·홈 헤드라인.
    public var display: FontToken
    /// 상세 여행 제목.
    public var titleLarge: FontToken
    /// 여행 만들기 헤드라인.
    public var titleMedium: FontToken
    /// 홈 앱 이름.
    public var titleSmall: FontToken
    /// 섹션 제목, 내비 제목.
    public var headline: FontToken
    /// 입력 값.
    public var bodyLarge: FontToken
    /// 카드 제목, 선택된 상단 탭, 로그인 버튼.
    public var bodyMediumStrong: FontToken
    /// 비선택 상단 탭, 플레이스홀더.
    public var bodyMedium: FontToken
    /// 상세 기간, 메모, 부제.
    public var bodySmall: FontToken
    /// CTA 버튼, 장소명.
    public var label: FontToken
    /// 선택 칩, 지역·기간 라벨.
    public var captionStrong: FontToken
    /// 보조 설명, 필드 라벨.
    public var caption: FontToken
    /// 태그, 배지, 선택된 탭바 라벨.
    public var microStrong: FontToken
    /// 비선택 탭바 라벨, 약관 문구.
    public var micro: FontToken

    public var provider: any FontProviding
}

public extension TypographyTokens {
    /// 시안(Noto Sans KR Regular·Bold) 스케일. 행간 배수는 시안 행간(px) ÷ 글자 크기다.
    ///
    /// Noto Sans KR 은 `FontRegistrar.registerBundledFonts()`로 등록한 뒤에야 적용된다.
    static let standard = TypographyTokens(
        display: FontToken(size: 24, weight: .bold, textStyle: .largeTitle, lineHeightMultiple: 1.4, tracking: -0.5),
        titleLarge: FontToken(size: 22, weight: .bold, textStyle: .title, lineHeightMultiple: 1.45, tracking: -0.5),
        titleMedium: FontToken(size: 20, weight: .bold, textStyle: .title2, lineHeightMultiple: 1.45),
        titleSmall: FontToken(size: 18, weight: .bold, textStyle: .title3, lineHeightMultiple: 1.45, tracking: -0.4),
        headline: FontToken(size: 16, weight: .bold, textStyle: .headline, lineHeightMultiple: 1.45),
        bodyLarge: FontToken(size: 16, weight: .regular, textStyle: .body, lineHeightMultiple: 1.45),
        bodyMediumStrong: FontToken(size: 14, weight: .bold, textStyle: .subheadline, lineHeightMultiple: 1.45),
        bodyMedium: FontToken(size: 14, weight: .regular, textStyle: .subheadline, lineHeightMultiple: 1.45),
        bodySmall: FontToken(size: 13, weight: .regular, textStyle: .footnote, lineHeightMultiple: 1.45),
        label: FontToken(size: 15, weight: .bold, textStyle: .callout, lineHeightMultiple: 1.45),
        captionStrong: FontToken(size: 12, weight: .bold, textStyle: .caption, lineHeightMultiple: 1.45),
        caption: FontToken(size: 12, weight: .regular, textStyle: .caption, lineHeightMultiple: 1.45),
        microStrong: FontToken(size: 11, weight: .bold, textStyle: .caption2, lineHeightMultiple: 1.45),
        micro: FontToken(size: 11, weight: .regular, textStyle: .caption2, lineHeightMultiple: 1.45),
        provider: CustomFontProvider { weight in
            boldWeights.contains(weight) ? FontRegistrar.PostScriptName.bold : FontRegistrar.PostScriptName.regular
        }
    )

    /// Bold 파일로 그릴 굵기. 번들에는 Regular·Bold 두 굵기만 있다.
    private static let boldWeights: Set<Font.Weight> = [.semibold, .bold, .heavy, .black]
}
