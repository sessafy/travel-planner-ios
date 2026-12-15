//
//  TermsWebView.swift
//  Login
//

import SwiftUI
import WebKit

/// 약관 본문을 그리는 `WKWebView`. 최소 지원 버전(iOS 17)에 SwiftUI `WebView`(iOS 26+)가 없어 감싼다.
///
/// 읽은 결과는 `phase` 바인딩으로 알린다. 읽기 시작(`.loading`)은 띄우는 쪽이 정한다. 뷰 갱신 중에 상태를 바꾸지 않기 위해서다.
/// `reloadToken` 이 바뀌면 마지막으로 읽으려던 주소를 다시 읽는다(실패 뒤 다시 시도).
/// 지금 떠 있는 페이지와 다른 사이트로 가는 링크는 시트 안에서 열지 않고 시스템(`openURL`)에 넘긴다.
struct TermsWebView: UIViewRepresentable {
    enum Phase: Equatable {
        case loading
        case loaded
        case failed(Failure)

        /// 실패 화면의 안내를 고르는 원인.
        enum Failure: Equatable {
            /// 연결 문제 등으로 응답을 받지 못했다.
            case connection
            /// 응답은 왔지만 4xx·5xx 라 본문으로 보이지 않았다.
            case server
        }

        /// 읽기 실패 뒤의 상태. 새 요청이 앞선 요청을 끊을 때 오는 취소(`NSURLErrorCancelled`)는
        /// 다음 요청이 상태를 정하므로 `nil`(그대로 둔다)이다.
        ///
        /// - Parameter rejectedResponse: 4xx·5xx 응답을 정책으로 취소한 직후인지. 이때 오는 WebKit 오류
        ///   (`frameLoadInterruptedByPolicyChange`)는 서버 실패다. 취소처럼 무시하면 로딩이 끝나지 않는다.
        static func afterFailure(_ error: any Error, rejectedResponse: Bool) -> Phase? {
            if rejectedResponse {
                return .failed(.server)
            }
            let nsError = error as NSError
            if nsError.domain == NSURLErrorDomain, nsError.code == NSURLErrorCancelled {
                return nil
            }
            return .failed(.connection)
        }

        /// 메인 프레임 응답을 본문으로 보여 줄지. 4xx·5xx 는 서버 오류 페이지라 실패로 본다.
        static func acceptsResponse(statusCode: Int) -> Bool {
            HTTPStatus.acceptable.contains(statusCode)
        }
    }

    /// 페이지 안에서 일어난 이동을 어디서 열지.
    enum LinkHandling: Equatable {
        /// 웹뷰가 그대로 진행한다.
        case allow
        /// 새 창(`target="_blank"`)으로 열린 같은 사이트 링크. 시트에는 창이 하나라 이 웹뷰에서 연다.
        case loadHere
        /// 다른 사이트나 http(s) 가 아닌 주소. 시스템에 넘긴다.
        case openExternally

        /// - Parameters:
        ///   - origin: 지금 떠 있는 페이지의 주소. 리다이렉트로 다른 호스트에 들어간 뒤에도 그 페이지 안 링크는 같은 사이트다.
        ///   - isUserInitiated: 사용자가 링크를 눌렀거나 새 창으로 열리는 이동. 리다이렉트·스크립트 이동은 막지 않는다.
        static func decide(for url: URL, from origin: URL, isUserInitiated: Bool, opensNewWindow: Bool) -> LinkHandling {
            let isWeb = url.scheme.map { WebScheme.allowed.contains($0.lowercased()) } ?? false
            let isSameSite = isWeb && url.host()?.lowercased() == origin.host()?.lowercased()
            if isSameSite {
                return opensNewWindow ? .loadHere : .allow
            }
            return isUserInitiated || opensNewWindow || !isWeb ? .openExternally : .allow
        }
    }

    /// 읽을 주소. 첫 읽기는 처음 주소, 다시 시도는 메인 프레임에서 마지막으로 읽으려던 주소(없으면 처음 주소)다.
    static func loadTarget(initial: URL, lastRequested: URL?, isFirstLoad: Bool) -> URL {
        isFirstLoad ? initial : lastRequested ?? initial
    }

    let url: URL
    let reloadToken: Int
    @Binding var phase: Phase

    func makeCoordinator() -> Coordinator {
        Coordinator(origin: url, phase: $phase)
    }

    func makeUIView(context: Context) -> WKWebView {
        // 약관은 읽기만 하므로 쿠키·캐시를 앱 밖과 나누지 않는다.
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = .clear
        context.coordinator.openURL = context.environment.openURL
        context.coordinator.load(url, in: webView, token: reloadToken)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.phase = $phase
        context.coordinator.openURL = context.environment.openURL
        guard context.coordinator.loadedToken != reloadToken else { return }
        context.coordinator.load(url, in: webView, token: reloadToken)
    }

    static func dismantleUIView(_ webView: WKWebView, coordinator _: Coordinator) {
        webView.stopLoading()
        webView.navigationDelegate = nil
        webView.uiDelegate = nil
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        init(origin: URL, phase: Binding<Phase>) {
            self.origin = origin
            self.phase = phase
        }

        var phase: Binding<Phase>
        var openURL: OpenURLAction?
        private(set) var loadedToken: Int?
        /// 처음 연 주소. 첫 읽기와, 아직 아무 페이지도 뜨지 않았을 때 링크 판정의 기준이다.
        private let origin: URL
        /// 메인 프레임에서 마지막으로 읽으려던 주소. 다시 시도는 처음 주소가 아니라 실패한 페이지를 다시 읽는다.
        /// 메인 프레임 이동을 허용하는 `decidePolicyFor navigationAction` 한 곳에서만 기록한다
        /// (새 창을 이 웹뷰에서 여는 `webView.load` 도 그 콜백을 다시 탄다).
        private var lastRequestedURL: URL?
        /// 4xx·5xx 응답을 정책으로 취소했다. 뒤따르는 실패 콜백이 서버 실패로 읽는다.
        /// 켜는 곳: `decidePolicyFor navigationResponse`(거절). 끄는 곳: `decidePolicyFor navigationAction`(새 이동 허용),
        /// `fail(with:)`(읽고 나서). 세 곳 밖에서 다루지 않는다.
        private var didRejectResponse = false

        /// 상태는 바꾸지 않는다. `updateUIView` 안에서 불리기 때문이다.
        func load(_ url: URL, in webView: WKWebView, token: Int) {
            let target = TermsWebView.loadTarget(
                initial: url,
                lastRequested: lastRequestedURL,
                isFirstLoad: loadedToken == nil
            )
            loadedToken = token
            webView.load(URLRequest(url: target))
        }

        /// 지금 떠 있는 페이지와 같은 사이트인지를 그 페이지 기준으로 판정한다(리다이렉트 뒤 앵커·목차 링크).
        private func linkHandling(
            for url: URL,
            in webView: WKWebView,
            isUserInitiated: Bool,
            opensNewWindow: Bool
        ) -> LinkHandling {
            LinkHandling.decide(
                for: url,
                from: webView.url ?? origin,
                isUserInitiated: isUserInitiated,
                opensNewWindow: opensNewWindow
            )
        }

        /// 새 창으로 가려던 이동을 처리한다. 시트에는 창이 하나라 같은 사이트는 이 웹뷰에서 연다.
        private func openNewWindow(_ request: URLRequest, in webView: WKWebView) {
            guard let url = request.url else { return }
            switch linkHandling(for: url, in: webView, isUserInitiated: true, opensNewWindow: true) {
            case .allow, .loadHere:
                webView.load(request)
            case .openExternally:
                openURL?(url)
            }
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor action: WKNavigationAction
        ) async -> WKNavigationActionPolicy {
            guard let url = action.request.url else { return .cancel }
            // iframe 같은 하위 프레임의 이동은 본문 일부라 그대로 둔다.
            if let frame = action.targetFrame, !frame.isMainFrame {
                return .allow
            }
            if action.targetFrame == nil {
                openNewWindow(action.request, in: webView)
                return .cancel
            }
            switch linkHandling(
                for: url,
                in: webView,
                isUserInitiated: action.navigationType == .linkActivated,
                opensNewWindow: false
            ) {
            case .allow, .loadHere:
                lastRequestedURL = url
                didRejectResponse = false
                return .allow
            case .openExternally:
                openURL?(url)
                return .cancel
            }
        }

        /// 정책으로 취소하면 `didFailProvisionalNavigation` 이 취소가 아닌 WebKit 오류로 와 `.failed` 가 된다.
        func webView(
            _: WKWebView,
            decidePolicyFor response: WKNavigationResponse
        ) async -> WKNavigationResponsePolicy {
            guard response.isForMainFrame,
                  let http = response.response as? HTTPURLResponse,
                  !Phase.acceptsResponse(statusCode: http.statusCode)
            else { return .allow }
            didRejectResponse = true
            return .cancel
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

        /// JS `window.open` 은 `decidePolicyFor` 를 거치지 않고 여기로 바로 온다. `target="_blank"` 앵커는
        /// `decidePolicyFor` 에서 이미 취소돼 여기까지 오지 않는다. 창은 만들지 않는다.
        func webView(
            _ webView: WKWebView,
            createWebViewWith _: WKWebViewConfiguration,
            for action: WKNavigationAction,
            windowFeatures _: WKWindowFeatures
        ) -> WKWebView? {
            openNewWindow(action.request, in: webView)
            return nil
        }

        private func fail(with error: any Error) {
            let rejected = didRejectResponse
            didRejectResponse = false
            guard let next = Phase.afterFailure(error, rejectedResponse: rejected) else { return }
            phase.wrappedValue = next
        }
    }

    private enum HTTPStatus {
        static let acceptable = 200 ..< 400
    }

    private enum WebScheme {
        static let allowed: Set<String> = ["http", "https"]
    }
}
