//
//  TermsAgreementViewState+Sample.swift
//  Login
//

public extension TermsAgreementViewState {
    /// 시안 86:1442 의 네 항목. 서버의 약관 목록으로 바꿀 자리다.
    static var sample: TermsAgreementViewState {
        TermsAgreementViewState(items: [
            TermsAgreementItem(
                id: SampleID.service,
                title: String(localized: "서비스 이용약관", bundle: .module),
                isRequired: true,
                hasDetail: true
            ),
            TermsAgreementItem(
                id: SampleID.privacy,
                title: String(localized: "개인정보 수집·이용", bundle: .module),
                isRequired: true,
                hasDetail: true
            ),
            TermsAgreementItem(
                id: SampleID.age,
                title: String(localized: "만 14세 이상이에요", bundle: .module),
                isRequired: true,
                hasDetail: false
            ),
            TermsAgreementItem(
                id: SampleID.marketing,
                title: String(localized: "마케팅 정보 수신", bundle: .module),
                isRequired: false,
                hasDetail: true
            ),
        ])
    }
}

private enum SampleID {
    static let service = "service"
    static let privacy = "privacy"
    static let age = "age"
    static let marketing = "marketing"
}
