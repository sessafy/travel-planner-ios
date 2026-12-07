//
//  CharacterCountValueTests.swift
//  DesignSystemTests
//

@testable import DesignSystem
import Testing

/// 글자 수 제한 필드의 VoiceOver 값. 보안 입력이면 원문이 값에 들어가면 안 된다.
@Suite("글자 수 접근성 값")
@MainActor
struct CharacterCountValueTests {
    private let secret = "pa55word"

    @Test
    func value_보안입력_원문없음() {
        let value = CharacterCountValueModifier.value(text: secret, limit: 20, isSecure: true)

        #expect(!value.contains(secret))
        #expect(value == DesignSystemStrings.characterCountAccessibilityValue(count: secret.count, limit: 20))
    }

    @Test
    func value_일반입력_원문과글자수() {
        let value = CharacterCountValueModifier.value(text: secret, limit: 20, isSecure: false)
        let count = DesignSystemStrings.characterCountAccessibilityValue(count: secret.count, limit: 20)

        #expect(value == "\(secret), \(count)")
    }

    @Test
    func value_빈값_글자수만() {
        let value = CharacterCountValueModifier.value(text: "", limit: 20, isSecure: false)

        #expect(value == DesignSystemStrings.characterCountAccessibilityValue(count: 0, limit: 20))
    }
}
