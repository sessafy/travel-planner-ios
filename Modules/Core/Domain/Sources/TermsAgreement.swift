//
//  TermsAgreement.swift
//  Domain
//

/// 약관 하나에 대한 동의 여부.
public struct TermsAgreement: Equatable, Sendable {
    /// 동의하는 약관의 `Terms.id`.
    public let termsID: Int64
    public let agreed: Bool

    public init(termsID: Int64, agreed: Bool) {
        self.termsID = termsID
        self.agreed = agreed
    }
}
