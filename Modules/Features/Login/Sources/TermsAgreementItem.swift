//
//  TermsAgreementItem.swift
//  Login
//

/// 약관 한 줄. 필수 여부에 따라 "[필수]"·"[선택]"이 앞에 붙는다.
public struct TermsAgreementItem: Identifiable, Equatable, Sendable {
    public init(id: String, title: String, isRequired: Bool, hasDetail: Bool) {
        self.id = id
        self.title = title
        self.isRequired = isRequired
        self.hasDetail = hasDetail
    }

    public let id: String
    public var title: String
    public var isRequired: Bool
    /// 오른쪽에 "보기"를 둘지. 만 14세 확인처럼 읽을 본문이 없는 항목은 끈다.
    public var hasDetail: Bool
}
