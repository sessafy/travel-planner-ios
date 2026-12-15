//
//  TermsAgreementItem.swift
//  Login
//

import Foundation

/// 약관 한 줄. 필수 여부에 따라 "[필수]"·"[선택]"이 앞에 붙는다.
public struct TermsAgreementItem: Identifiable, Equatable, Sendable {
    public init(id: String, title: String, isRequired: Bool, detailURL: URL?) {
        self.id = id
        self.title = title
        self.isRequired = isRequired
        self.detailURL = detailURL
    }

    public let id: String
    public var title: String
    public var isRequired: Bool
    /// "보기"로 여는 약관 본문 주소. 만 14세 확인처럼 읽을 본문이 없는 항목은 `nil` 이고 "보기"를 숨긴다.
    public var detailURL: URL?
}
