//
//  TripNameRuleTests.swift
//  TripTests
//

import Testing
@testable import Trip

@Suite("TripNameRule")
struct TripNameRuleTests {
    @Test
    func counter_이름_글자수와최대길이() {
        #expect(TripNameRule.counter(for: "강릉 바다 보러 가자") == "11/15")
    }

    @Test
    func counter_빈이름_0() {
        #expect(TripNameRule.counter(for: "") == "0/15")
    }
}
