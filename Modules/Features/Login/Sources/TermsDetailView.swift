//
//  TermsDetailView.swift
//  Login
//

import DesignSystem
import SwiftUI

/// 약관 "보기"로 여는 본문 화면. 약관 동의 화면 위에 시트로 뜨고, 서버가 준 주소를 앱 안 웹뷰로 그린다.
///
/// 가입 도중이라 앱을 떠나지 않게 외부 브라우저 대신 앱 안에서 연다.
struct TermsDetailView: View {
    let detail: TermsDetail

    @State private var phase: TermsWebView.Phase = .loading
    @State private var reloadToken = 0
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme

    var body: some View {
        NavigationStack {
            content
                .background(theme.colors.background.ignoresSafeArea())
                .navigationTitle(detail.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            dismiss()
                        } label: {
                            Image(.close)
                                .appIcon(\.md)
                                .foregroundStyle(theme.colors.textPrimary)
                        }
                        .accessibilityLabel(String(localized: "닫기", bundle: .module))
                    }
                }
        }
    }

    /// 웹뷰는 실패해도 남겨 둔다. 다시 시도가 같은 웹뷰로 다시 읽어야 해서다.
    private var content: some View {
        ZStack {
            TermsWebView(url: detail.url, reloadToken: reloadToken, phase: $phase)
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
