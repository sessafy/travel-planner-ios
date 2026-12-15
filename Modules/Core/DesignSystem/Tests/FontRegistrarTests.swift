//
//  FontRegistrarTests.swift
//  DesignSystemTests
//

@testable import DesignSystem
import SwiftUI
import Testing
import UIKit

@Suite("번들 폰트 등록")
@MainActor
struct FontRegistrarTests {
    private static let sampleSize: CGFloat = 14

    /// 등록이 빠지면 `Font.custom`이 경고 없이 시스템 폰트로 대체되므로 이름으로 직접 만들어 본다.
    @Test(arguments: [
        FontRegistrar.PostScriptName.regular,
        FontRegistrar.PostScriptName.medium,
        FontRegistrar.PostScriptName.bold,
        FontRegistrar.PostScriptName.extraBold,
    ])
    func registerBundledFonts_등록후_PostScript이름으로UIFont생성성공(name: String) throws {
        try FontRegistrar.registerBundledFonts()

        #expect(UIFont(name: name, size: Self.sampleSize) != nil)
    }

    /// 앱·데모·테스트가 각각 부르므로 이미 등록된 경우를 에러로 보면 안 된다.
    @Test
    func registerBundledFonts_두번호출_에러없음() throws {
        try FontRegistrar.registerBundledFonts()
        try FontRegistrar.registerBundledFonts()
    }

    @Test
    func registerFonts_없는파일_fontFileNotFound() {
        let missing = "MissingFont-Regular"

        #expect(throws: FontRegistrar.RegistrationError.fontFileNotFound(missing)) {
            try FontRegistrar.registerFonts(named: [missing], in: .main)
        }
    }

    /// 표준 스케일이 실제로 번들 폰트 이름을 고르는지 확인한다. 굵기 매핑이 바뀌면 시안과 글꼴이 달라진다.
    @Test(arguments: [
        (Font.Weight.regular, FontRegistrar.PostScriptName.regular),
        (Font.Weight.bold, FontRegistrar.PostScriptName.bold),
        (Font.Weight.semibold, FontRegistrar.PostScriptName.bold),
        (Font.Weight.medium, FontRegistrar.PostScriptName.medium),
        (Font.Weight.heavy, FontRegistrar.PostScriptName.extraBold),
        (Font.Weight.black, FontRegistrar.PostScriptName.extraBold),
    ])
    func standardProvider_굵기별_번들폰트이름선택(weight: Font.Weight, expected: String) throws {
        let provider = try #require(TypographyTokens.standard.provider as? CustomFontProvider)

        #expect(provider.postScriptName(weight) == expected)
    }

    /// 행간은 시안 행간에서 글꼴 실제 행 높이를 빼서 구한다. 시스템 폰트 값을 쓰면 Noto 행간이 시안보다 넓어진다.
    @Test
    func customProviderLineHeight_등록후_번들폰트행높이반환() throws {
        try FontRegistrar.registerBundledFonts()
        let provider = try #require(TypographyTokens.standard.provider as? CustomFontProvider)
        let font = try #require(UIFont(name: FontRegistrar.PostScriptName.bold, size: Self.sampleSize))

        #expect(provider.lineHeight(size: Self.sampleSize, weight: .bold) == font.lineHeight)
    }
}
