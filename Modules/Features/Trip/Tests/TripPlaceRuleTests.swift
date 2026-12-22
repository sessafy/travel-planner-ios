//
//  TripPlaceRuleTests.swift
//  TripTests
//

import Testing
@testable import Trip

/// 서버 명세의 장소명 30자, 주소 60자, 메모 100자.
@Suite("TripPlaceRule")
struct TripPlaceRuleTests {
    @Test
    func isWithinLimits_모두최대길이_true() {
        #expect(TripPlaceRule.isWithinLimits(name: text(30), address: text(60), memo: text(100)))
    }

    @Test(arguments: [(31, 0, 0), (1, 61, 0), (1, 0, 101)])
    func isWithinLimits_하나라도초과_false(name: Int, address: Int, memo: Int) {
        #expect(!TripPlaceRule.isWithinLimits(name: text(name), address: text(address), memo: text(memo)))
    }

    /// 앞뒤 공백은 서버에 보내지 않는다.
    @Test
    func nameError_앞뒤공백을빼면최대길이_nil() {
        #expect(TripPlaceRule.nameError(for: "  \(text(30))\n") == nil)
    }

    @Test
    func errors_초과_칸마다최대길이안내() {
        #expect(TripPlaceRule.nameError(for: text(31)) == "장소명은 30자까지 쓸 수 있어요")
        #expect(TripPlaceRule.addressError(for: text(61)) == "주소는 60자까지 쓸 수 있어요")
        #expect(TripPlaceRule.memoError(for: text(101)) == "메모는 100자까지 쓸 수 있어요")
    }

    private func text(_ length: Int) -> String {
        String(repeating: "가", count: length)
    }
}
