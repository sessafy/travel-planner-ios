//
//  KakaoShareLinkTests.swift
//  TravelPlannerTests
//

import Foundation
import Testing
@testable import TravelPlanner

@Suite("카카오톡 공유 링크")
struct KakaoShareLinkTests {
    @Test
    func executionParams_링크_링크키에담음() {
        let params = KakaoShareLink.executionParams(link: "travelplanner://invite/K7Q2MX")

        #expect(params == ["link": "travelplanner://invite/K7Q2MX"])
    }

    @Test
    func appLink_카카오공유URL_실은링크를돌려줌() throws {
        let url = try #require(URL(string: "kakaoabc123://kakaolink?link=travelplanner%3A%2F%2Finvite%2FK7Q2MX"))

        #expect(KakaoShareLink.appLink(from: url) == URL(string: "travelplanner://invite/K7Q2MX"))
    }

    @Test
    func appLink_로그인콜백URL_nil() throws {
        let url = try #require(URL(string: "kakaoabc123://oauth?code=abc"))

        #expect(KakaoShareLink.appLink(from: url) == nil)
    }

    @Test
    func appLink_링크파라미터없음_nil() throws {
        let url = try #require(URL(string: "kakaoabc123://kakaolink?from=talk"))

        #expect(KakaoShareLink.appLink(from: url) == nil)
    }

    @Test
    func appLink_앱스킴URL_nil() throws {
        let url = try #require(URL(string: "travelplanner://kakaolink?link=travelplanner%3A%2F%2Finvite%2FK7Q2MX"))

        #expect(KakaoShareLink.appLink(from: url) == nil)
    }
}
