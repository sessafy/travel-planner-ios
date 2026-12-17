//
//  TermsDetailView.swift
//  Login
//

import DesignSystem
import SwiftUI

/// 약관 "보기"로 여는 본문 화면. 약관 동의 화면 위에 시트로 뜨고, 서버가 준 주소를 앱 안 웹뷰로 그린다.
///
/// 가입 도중이라 앱을 떠나지 않게 외부 브라우저 대신 앱 안에서 연다.
/// 내용은 `TermsDocumentScreen` 이 그리고, 이 뷰는 시트에 내비게이션 막대를 붙이려고 스택으로 감싼다.
struct TermsDetailView: View {
    let detail: TermsDetail

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            TermsDocumentScreen(title: detail.title, onClose: { dismiss() }) {
                TermsDocumentContent(url: detail.url)
            }
        }
    }
}
