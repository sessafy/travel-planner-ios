//
//  TermsDocumentScreen.swift
//  Login
//

import DesignSystem
import SwiftUI

/// 약관 본문 시트의 한 화면. 가운데 제목과 오른쪽 닫기 버튼을 내비게이션 막대에 둔다.
///
/// 스택은 띄우는 쪽이 준다. 약관 동의의 "보기"는 `TermsDetailView` 가, 라우터 시트(`ServiceTermsView`)는 `RootView` 가 준다.
struct TermsDocumentScreen<Content: View>: View {
    let title: String
    let onClose: () -> Void
    @ViewBuilder let content: Content

    @Environment(\.theme) private var theme

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(theme.colors.background.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: onClose) {
                        Image(.close)
                            .appIcon(\.md)
                            .foregroundStyle(theme.colors.textPrimary)
                    }
                    .accessibilityLabel(String(localized: "닫기", bundle: .module))
                }
            }
    }
}
