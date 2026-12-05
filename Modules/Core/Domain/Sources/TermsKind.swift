//
//  TermsKind.swift
//  Domain
//

/// 약관 종류.
public enum TermsKind: Equatable, Hashable, Sendable, CaseIterable {
    /// 서비스 이용약관.
    case service
    /// 개인정보 처리방침.
    case privacy
    /// 만 14세 이상 확인.
    case age14
    /// 마케팅 정보 수신.
    case marketing
}
