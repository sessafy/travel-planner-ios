//
//  ColorTokenContrastPairs.swift
//  DesignSystem
//

import SwiftUI

/// 대비 검사를 수행할 토큰 조합 목록.
///
/// 테스트와 진단 프리뷰가 같은 목록을 참조해야, 테스트가 실패했을 때
/// 프리뷰에서 곧바로 원인을 확인할 수 있다.
public enum ColorTokenContrastPairs {
    /// 검사할 전경·배경 토큰 한 쌍과 통과 기준.
    public struct Pair {
        public let name: String
        public let foreground: KeyPath<ColorTokens, Color>
        public let background: KeyPath<ColorTokens, Color>
        public let threshold: Double

        public init(
            name: String,
            foreground: KeyPath<ColorTokens, Color>,
            background: KeyPath<ColorTokens, Color>,
            threshold: Double
        ) {
            self.name = name
            self.foreground = foreground
            self.background = background
            self.threshold = threshold
        }

        /// 아래 목록을 표처럼 한 줄씩 적기 위한 축약형.
        init(
            _ name: String,
            _ foreground: KeyPath<ColorTokens, Color>,
            _ background: KeyPath<ColorTokens, Color>,
            _ threshold: Double
        ) {
            self.init(name: name, foreground: foreground, background: background, threshold: threshold)
        }
    }

    private static let normalText = ColorContrast.Level.aa.threshold(isLargeText: false)
    private static let nonText = ColorContrast.Level.nonTextThreshold

    /// 본문 텍스트. 가장 엄격한 기준을 적용한다.
    public static let text: [Pair] = [
        Pair("textPrimary / background", \.textPrimary, \.background, normalText),
        Pair("textPrimary / surface", \.textPrimary, \.surface, normalText),
        Pair("textSecondary / background", \.textSecondary, \.background, normalText),
        Pair("textSecondary / surface", \.textSecondary, \.surface, normalText),
        Pair("onAccent / accent", \.onAccent, \.accent, normalText),
        Pair("onAccent / accentPressed", \.onAccent, \.accentPressed, normalText),
        Pair("onAccent / accentBadge", \.onAccent, \.accentBadge, normalText),
        Pair("accentText / background", \.accentText, \.background, normalText),
        Pair("textBody / surfaceMuted", \.textBody, \.surfaceMuted, normalText),
        Pair("textPrimary / surfaceMuted", \.textPrimary, \.surfaceMuted, normalText),
        Pair("textPrimary / surfacePressed", \.textPrimary, \.surfacePressed, normalText),
    ]

    /// 상태 색. 배지·배너처럼 옅은 배경 위에 놓인다.
    public static let status: [Pair] = [
        Pair("success / successSubtle", \.success, \.successSubtle, normalText),
        Pair("warning / warningSubtle", \.warning, \.warningSubtle, normalText),
        Pair("danger / dangerSubtle", \.danger, \.dangerSubtle, normalText),
        Pair("info / infoSubtle", \.info, \.infoSubtle, normalText),
        Pair("accentText / accentSubtle", \.accentText, \.accentSubtle, normalText),
    ]

    /// 보조 텍스트와 비텍스트 요소. 완화된 기준을 적용한다.
    ///
    /// 시안 값이 기준에 못 미쳐 일부러 뺀 조합이 있다. 이유는 각 토큰의 문서 주석에 있다.
    /// - `textTertiary / background`(약 2.8:1): 플레이스홀더와 장식 아이콘(배너 닫기, 상태 화면 아이콘)에만 쓴다.
    ///   읽어야 하는 글자(안내 메시지, 진행률 숫자)는 `textSecondary` 를 쓴다.
    /// - `borderStrong / surface`(약 1.4:1): 컨트롤은 글자로 식별한다.
    /// - `accent / background`(약 1.7:1): 채움 색이고 위 글자로 식별한다.
    /// - `accentBorder / background`(약 2.7:1): 선택 밑줄·테두리. 선택 상태는 글자 굵기·색과 접근성 trait로도 알린다.
    public static let supporting: [Pair] = [
        Pair("danger / background", \.danger, \.background, nonText),
    ]

    public static var all: [Pair] {
        text + status + supporting
    }
}
