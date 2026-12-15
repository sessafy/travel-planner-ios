//
//  TermsDetail.swift
//  Login
//

import Foundation

/// "보기"로 띄운 약관 본문 시트의 내용. 본문 주소가 있는 항목에서만 만들어져 시트가 빈 채로 뜨지 않는다.
struct TermsDetail: Identifiable, Equatable {
    /// 본문 주소가 없는 항목(만 14세 확인 등)이면 `nil`.
    init?(item: TermsAgreementItem) {
        guard let url = item.detailURL else { return nil }
        id = item.id
        title = item.title
        self.url = url
    }

    let id: TermsAgreementItem.ID
    let title: String
    let url: URL
}
