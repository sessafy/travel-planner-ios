//
//  TermsWebViewTests.swift
//  LoginTests
//

import Foundation
@testable import Login
import Testing

@Suite("약관 본문 웹뷰")
struct TermsWebViewTests {
    private let initial = URL(filePath: "/terms")
    private let page = URL(filePath: "/terms/privacy")

    // MARK: - 읽기 실패

    /// 다시 읽을 때 앞 요청이 끊기며 오는 취소가 실패로 튀면 안 된다.
    @Test
    func phaseAfterFailure_cancelled_nil() {
        let error = URLError(.cancelled)

        #expect(TermsWebView.Phase.afterFailure(error, rejectedResponse: false) == nil)
    }

    @Test
    func phaseAfterFailure_offline_연결실패() {
        let error = URLError(.notConnectedToInternet)

        #expect(TermsWebView.Phase.afterFailure(error, rejectedResponse: false) == .failed(.connection))
    }

    /// 4xx·5xx 응답을 정책으로 취소하면 이 WebKit 오류가 온다. 취소처럼 무시하면 로딩이 끝나지 않는다.
    @Test
    func phaseAfterFailure_정책취소오류_무시하지않음() {
        let error = NSError(domain: PolicyChangeError.domain, code: PolicyChangeError.code)

        #expect(TermsWebView.Phase.afterFailure(error, rejectedResponse: false) == .failed(.connection))
        #expect(TermsWebView.Phase.afterFailure(error, rejectedResponse: true) == .failed(.server))
    }

    /// 응답을 거절한 직후라면 어떤 오류로 오든 서버 실패다(연결 문제로 안내하지 않는다).
    @Test
    func phaseAfterFailure_응답거절뒤취소_서버실패() {
        let error = URLError(.cancelled)

        #expect(TermsWebView.Phase.afterFailure(error, rejectedResponse: true) == .failed(.server))
    }

    // MARK: - 읽을 주소

    @Test
    func loadTarget_첫읽기_처음주소() {
        #expect(TermsWebView.loadTarget(initial: initial, lastRequested: page, isFirstLoad: true) == initial)
    }

    /// 본문 안 링크로 갔다가 실패하면 처음 약관 화면이 아니라 그 페이지를 다시 읽는다.
    @Test
    func loadTarget_다시시도_마지막주소() {
        #expect(TermsWebView.loadTarget(initial: initial, lastRequested: page, isFirstLoad: false) == page)
    }

    @Test
    func loadTarget_다시시도마지막주소없음_처음주소() {
        #expect(TermsWebView.loadTarget(initial: initial, lastRequested: nil, isFirstLoad: false) == initial)
    }

    // MARK: - 응답 상태 코드

    @Test(arguments: [200, 204, 304])
    func acceptsResponse_성공과리다이렉트_보여줌(statusCode: Int) {
        #expect(TermsWebView.Phase.acceptsResponse(statusCode: statusCode))
    }

    /// 오류 페이지를 약관 본문처럼 보여 주지 않는다.
    @Test(arguments: [400, 404, 500, 503])
    func acceptsResponse_오류_실패(statusCode: Int) {
        #expect(!TermsWebView.Phase.acceptsResponse(statusCode: statusCode))
    }
}

/// 응답을 정책으로 취소했을 때 오는 오류(`WebKitErrorFrameLoadInterruptedByPolicyChange`).
/// `WKError.Code` 에 없는 레거시 WebKit 도메인이라 값을 직접 둔다.
private enum PolicyChangeError {
    static let domain = "WebKitErrorDomain"
    static let code = 102
}
