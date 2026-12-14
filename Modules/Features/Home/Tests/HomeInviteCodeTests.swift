//
//  HomeInviteCodeTests.swift
//  HomeTests
//

@testable import Home
import Testing

@Suite("HomeInviteCode")
struct HomeInviteCodeTests {
    @Test(arguments: ["", "   ", "\n\t "])
    func normalized_공백만_nil(input: String) {
        #expect(HomeInviteCode.normalized(input) == nil)
    }

    @Test
    func normalized_소문자_대문자() {
        #expect(HomeInviteCode.normalized("k7q2mx") == "K7Q2MX")
    }

    @Test
    func normalized_앞뒤공백_지운다() {
        #expect(HomeInviteCode.normalized("  K7Q2MX \n") == "K7Q2MX")
    }
}
