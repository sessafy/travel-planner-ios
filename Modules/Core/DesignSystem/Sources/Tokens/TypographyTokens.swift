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
        header: FontToken,
        bodyLarge: FontToken,
        bodyRelaxed: FontToken,
        bodyMediumStrong: FontToken,
        bodyMedium: FontToken,
        bodySmall: FontToken,
        label: FontToken,
        labelSmall: FontToken,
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
        self.header = header
        self.bodyLarge = bodyLarge
        self.bodyRelaxed = bodyRelaxed
        self.bodyMediumStrong = bodyMediumStrong
        self.bodyMedium = bodyMedium
        self.bodySmall = bodySmall
        self.label = label
        self.labelSmall = labelSmall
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
    /// 섹션 제목. 가이드 Heading.
    public var headline: FontToken
    /// 상단 바 제목. 가이드 Header.
    public var header: FontToken
    /// 큰 입력 값.
    public var bodyLarge: FontToken
    /// 팝업·시트 설명. 가이드 Body L.
    public var bodyRelaxed: FontToken
    /// 카드 제목, 선택된 상단 탭, 로그인 버튼.
    public var bodyMediumStrong: FontToken
    /// 비선택 상단 탭, 플레이스홀더.
    public var bodyMedium: FontToken
    /// 상세 기간, 메모, 부제.
    public var bodySmall: FontToken
    /// CTA 버튼, 목록 장소명. 가이드 Button.
    public var label: FontToken
    /// 입력 필드 라벨. 가이드 Label S.
    public var labelSmall: FontToken
    /// 선택 칩, 지역·기간 라벨.
    public var captionStrong: FontToken
    /// 보조 설명, 필드 라벨.
    public var caption: FontToken
    /// 태그, 배지, 선택된 탭바 라벨.
    public var microStrong: FontToken
    /// 하단 탭 라벨, 약관 문구. 가이드 Tiny.
    public var micro: FontToken

    public var provider: any FontProviding
}

public extension TypographyTokens {
    /// Figma「1차 디자인 가이드」(node 73-2) 01 타이포그래피 스케일. 행간 배수는 가이드 행간(px) ÷ 글자 크기다.
    ///
    /// 가이드 이름과의 대응: Display=display, Title 1~3=titleLarge·titleMedium·titleSmall, Heading=headline,
    /// Header=header, Body L=bodyRelaxed, Button=label, Body=bodyMedium, Label=bodyMediumStrong,
    /// Caption L=bodySmall, Label S=labelSmall, Caption=caption, Chip=captionStrong, Tag=microStrong, Tiny=micro.
    /// bodyLarge(16 Regular)는 가이드에 없지만 기존 화면이 쓰고 있어 남겨 둔다.
    ///
    /// Noto Sans KR 은 `FontRegistrar.registerBundledFonts()`로 등록한 뒤에야 적용된다.
    static let standard = TypographyTokens(
        display: FontToken(size: 24, weight: .heavy, textStyle: .largeTitle, lineHeightMultiple: 34 / 24, tracking: -0.5),
        titleLarge: FontToken(size: 22, weight: .heavy, textStyle: .title, lineHeightMultiple: 32 / 22, tracking: -0.5),
        titleMedium: FontToken(size: 20, weight: .heavy, textStyle: .title2, lineHeightMultiple: 29 / 20, tracking: -0.4),
        titleSmall: FontToken(size: 18, weight: .heavy, textStyle: .title3, lineHeightMultiple: 26 / 18),
        headline: FontToken(size: 16, weight: .heavy, textStyle: .headline, lineHeightMultiple: 23 / 16),
        header: FontToken(size: 16, weight: .bold, textStyle: .headline, lineHeightMultiple: 23 / 16),
        bodyLarge: FontToken(size: 16, weight: .regular, textStyle: .body, lineHeightMultiple: 1.45),
        bodyRelaxed: FontToken(size: 15, weight: .regular, textStyle: .callout, lineHeightMultiple: 24 / 15),
        bodyMediumStrong: FontToken(size: 14, weight: .bold, textStyle: .subheadline, lineHeightMultiple: 20 / 14),
        bodyMedium: FontToken(size: 14, weight: .regular, textStyle: .subheadline, lineHeightMultiple: 20 / 14),
        bodySmall: FontToken(size: 13, weight: .regular, textStyle: .footnote, lineHeightMultiple: 19 / 13),
        label: FontToken(size: 15, weight: .bold, textStyle: .callout, lineHeightMultiple: 22 / 15),
        labelSmall: FontToken(size: 13, weight: .bold, textStyle: .footnote, lineHeightMultiple: 19 / 13),
        captionStrong: FontToken(size: 12, weight: .bold, textStyle: .caption, lineHeightMultiple: 17 / 12),
        caption: FontToken(size: 12, weight: .regular, textStyle: .caption, lineHeightMultiple: 17 / 12),
        microStrong: FontToken(size: 11, weight: .bold, textStyle: .caption2, lineHeightMultiple: 16 / 11),
        micro: FontToken(size: 11, weight: .medium, textStyle: .caption2, lineHeightMultiple: 16 / 11),
        provider: CustomFontProvider(postScriptName: postScriptName(for:))
    )

    /// 굵기를 번들 폰트 파일로 옮긴다. 번들에는 Regular(400)·Medium(500)·Bold(700)·ExtraBold(800)가 있다.
    ///
    /// 번들에 없는 굵기는 가까운 파일로 내린다: 얇은 굵기는 Regular, SemiBold 는 Bold, Black 은 ExtraBold.
    private nonisolated static func postScriptName(for weight: Font.Weight) -> String {
        switch weight {
        case .medium: FontRegistrar.PostScriptName.medium
        case .semibold, .bold: FontRegistrar.PostScriptName.bold
        case .heavy, .black: FontRegistrar.PostScriptName.extraBold
        default: FontRegistrar.PostScriptName.regular
        }
    }
}
