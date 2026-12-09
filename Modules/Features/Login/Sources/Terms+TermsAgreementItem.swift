//
//  Terms+TermsAgreementItem.swift
//  Login
//

import Domain

extension Terms {
    /// 약관 화면의 한 줄. 볼 내용이 없는 약관(만 14세 이상 확인 등)은 "보기"를 숨긴다.
    var agreementItem: TermsAgreementItem {
        TermsAgreementItem(
            id: Self.itemID(for: id),
            title: title,
            isRequired: isRequired,
            hasDetail: contentURL != nil
        )
    }

    /// 화면 항목 ID 와 서버 약관 ID 를 잇는다.
    static func itemID(for termsID: Int64) -> TermsAgreementItem.ID {
        String(termsID)
    }
}
