//
//  TermsDocumentContent.swift
//  Login
//

import DesignSystem
import SwiftUI

/// 약관 주소를 웹뷰로 읽고, 읽는 중·실패를 그 위에 덮는다.
struct TermsDocumentContent: View {
    let url: URL

    @State private var phase: TermsWebView.Phase = .loading
    @State private var reloadToken = 0

    /// 웹뷰는 실패해도 남겨 둔다. 다시 시도가 같은 웹뷰로 다시 읽어야 해서다.
    var body: some View {
        ZStack {
            TermsWebView(url: url, reloadToken: reloadToken, phase: $phase)
                .opacity(phase == .loaded ? 1 : 0)
            switch phase {
            case .loading:
                AppLoadingView()
            case .loaded:
                EmptyView()
            case let .failed(failure):
                AppStatusView(
                    icon: icon(for: failure),
                    title: String(localized: "약관을 불러오지 못했어요", bundle: .module),
                    message: message(for: failure),
                    primaryAction: AppStatusAction(title: String(localized: "다시 시도", bundle: .module)) {
                        // 상태 전환은 여기서 한다. 웹뷰는 뷰 갱신 중에 다시 읽기만 시작한다.
                        phase = .loading
                        reloadToken += 1
                    }
                )
            }
        }
    }

    /// 서버 실패에 와이파이 끊김 아이콘을 쓰면 연결 문제로 읽힌다.
    private func icon(for failure: TermsWebView.Phase.Failure) -> AppIcon {
        switch failure {
        case .connection:
            .offline
        case .server:
            .warning
        }
    }

    private func message(for failure: TermsWebView.Phase.Failure) -> String {
        switch failure {
        case .connection:
            String(localized: "연결을 확인하고 다시 시도해주세요.", bundle: .module)
        case .server:
            String(localized: "잠시 후 다시 시도해주세요.", bundle: .module)
        }
    }
}
