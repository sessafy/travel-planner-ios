//
//  TermsAgreementViewState.swift
//  Login
//

/// 약관 동의 화면(시안 86:1442)이 그리는 항목 목록.
///
/// 서버 연동 전이라 항목은 샘플(`+Sample`)에서 온다. 체크 상태는 화면이 `TermsAgreementSelection`으로 들고 있다.
public struct TermsAgreementViewState: Equatable, Sendable {
    public init(items: [TermsAgreementItem]) {
        self.items = items
    }

    public var items: [TermsAgreementItem]
}
