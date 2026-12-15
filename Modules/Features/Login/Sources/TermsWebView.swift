//
//  TermsWebView.swift
//  Login
//

import SwiftUI
import WebKit

/// 약관 본문을 그리는 `WKWebView`. 최소 지원 버전(iOS 17)에 SwiftUI `WebView`(iOS 26+)가 없어 감싼다.
///
/// 읽기 상태는 `phase` 바인딩으로 알린다. `reloadToken` 이 바뀌면 같은 주소를 다시 읽는다(실패 뒤 다시 시도).
struct TermsWebView: UIViewRepresentable {
    enum Phase: Equatable {
        case loading
        case loaded
        case failed
    }

    let url: URL
    let reloadToken: Int
    @Binding var phase: Phase

    func makeCoordinator() -> Coordinator {
        Coordinator(phase: $phase)
    }

    func makeUIView(context: Context) -> WKWebView {
        // 약관은 읽기만 하므로 쿠키·캐시를 앱 밖과 나누지 않는다.
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = .clear
        context.coordinator.load(url, in: webView, token: reloadToken)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.phase = $phase
        guard context.coordinator.loadedToken != reloadToken else { return }
        context.coordinator.load(url, in: webView, token: reloadToken)
    }

    static func dismantleUIView(_ webView: WKWebView, coordinator _: Coordinator) {
        webView.stopLoading()
        webView.navigationDelegate = nil
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate {
        init(phase: Binding<Phase>) {
            self.phase = phase
        }

        var phase: Binding<Phase>
        private(set) var loadedToken: Int?

        func load(_ url: URL, in webView: WKWebView, token: Int) {
            loadedToken = token
            phase.wrappedValue = .loading
            webView.load(URLRequest(url: url))
        }

        func webView(_: WKWebView, didFinish _: WKNavigation?) {
            phase.wrappedValue = .loaded
        }

        func webView(_: WKWebView, didFail _: WKNavigation?, withError error: any Error) {
            fail(with: error)
        }

        func webView(_: WKWebView, didFailProvisionalNavigation _: WKNavigation?, withError error: any Error) {
            fail(with: error)
        }

        /// 새 요청이 앞선 요청을 끊으면 `NSURLErrorCancelled` 가 온다. 다음 요청이 상태를 정하므로 실패로 보지 않는다.
        private func fail(with error: any Error) {
            let nsError = error as NSError
            guard !(nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled) else { return }
            phase.wrappedValue = .failed
        }
    }
}
