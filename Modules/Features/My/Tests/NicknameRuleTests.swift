//
//  NicknameRuleTests.swift
//  MyTests
//

import Foundation
@testable import My
import Testing

@Suite("닉네임 규칙")
struct NicknameRuleTests {
    @Test
    func validate_빈값_empty() {
        #expect(NicknameRule.validate("") == .empty)
    }

    @Test
    func validate_1자_tooShort() {
        #expect(NicknameRule.validate("가") == .tooShort)
    }

    @Test
    func validate_2자_통과() {
        #expect(NicknameRule.validate("가나") == nil)
    }

    /// 붙여넣은 한글이 자모로 나뉜 형태(NFD)여도 화면에 보이는 대로 판정한다.
    @Test
    func validate_NFD한글_통과() {
        let decomposed = "여행구름".decomposedStringWithCanonicalMapping
        #expect(decomposed.unicodeScalars.count > decomposed.count)
        #expect(NicknameRule.validate(decomposed) == nil)
    }

    @Test
    func validate_13자_통과() {
        #expect(NicknameRule.validate("가나다라마바사아자차카타파") == nil)
    }

    @Test
    func validate_14자_tooLong() {
        #expect(NicknameRule.validate("가나다라마바사아자차카타파하") == .tooLong)
    }

    @Test
    func validate_공백포함_invalidCharacters() {
        #expect(NicknameRule.validate("여행 구름") == .invalidCharacters)
    }

    @Test
    func validate_특수문자_invalidCharacters() {
        #expect(NicknameRule.validate("여행!구름") == .invalidCharacters)
    }

    @Test
    func validate_이모지_invalidCharacters() {
        #expect(NicknameRule.validate("여행☁️") == .invalidCharacters)
    }

    @Test
    func validate_한글영문숫자혼합_통과() {
        #expect(NicknameRule.validate("구름Cloud7") == nil)
    }

    /// 조합 중 자모에 오류를 내면 한 글자 칠 때마다 오류 문구가 깜빡인다.
    @Test
    func validate_조합중자모_통과() {
        #expect(NicknameRule.validate("여행ㄱ") == nil)
    }

    /// 글자 수는 자모가 아니라 음절로 센다. 13음절은 바이트·스칼라로는 더 길다.
    @Test
    func validate_한글13음절_스칼라수와무관하게통과() {
        let nickname = "여행가는구름여행가는구름여"

        #expect(nickname.count == NicknameRule.maximumLength)
        #expect(NicknameRule.validate(nickname) == nil)
    }
}
