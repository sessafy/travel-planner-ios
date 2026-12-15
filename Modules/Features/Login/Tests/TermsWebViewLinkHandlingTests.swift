//
//  TermsWebViewLinkHandlingTests.swift
//  LoginTests
//

import Foundation
@testable import Login
import Testing

@Suite("약관 본문 링크 처리")
struct TermsWebViewLinkHandlingTests {
    private let origin = URL(string: "https://terms.example.com/service")
    private let sameSite = URL(string: "https://TERMS.example.com/privacy")
    private let otherSite = URL(string: "https://other.example.com/")
    private let mail = URL(string: "mailto:help@example.com")

    private func decide(
        _ url: URL?,
        isUserInitiated: Bool = true,
        opensNewWindow: Bool = false
    ) throws -> TermsWebView.LinkHandling {
        try TermsWebView.LinkHandling.decide(
            for: #require(url),
            from: #require(origin),
            isUserInitiated: isUserInitiated,
            opensNewWindow: opensNewWindow
        )
    }

    @Test
    func decide_같은사이트링크_그대로진행() throws {
        #expect(try decide(sameSite) == .allow)
    }

    /// `target="_blank"` 는 시트에 창이 하나라 눌러도 아무 일이 없었다.
    @Test
    func decide_같은사이트새창_이웹뷰에서열기() throws {
        #expect(try decide(sameSite, opensNewWindow: true) == .loadHere)
    }

    @Test
    func decide_다른사이트링크_외부로() throws {
        #expect(try decide(otherSite) == .openExternally)
    }

    @Test
    func decide_다른사이트새창_외부로() throws {
        #expect(try decide(otherSite, isUserInitiated: false, opensNewWindow: true) == .openExternally)
    }

    /// 약관 서버가 다른 호스트로 리다이렉트해도 본문을 읽을 수 있어야 한다.
    @Test
    func decide_다른사이트리다이렉트_그대로진행() throws {
        #expect(try decide(otherSite, isUserInitiated: false) == .allow)
    }

    @Test
    func decide_웹이아닌주소_외부로() throws {
        #expect(try decide(mail, isUserInitiated: false) == .openExternally)
    }
}
