//
//  SignInResult.swift
//  Domain
//

/// 로그인에 성공한 뒤 이어서 갈 곳.
public enum SignInResult: Equatable, Sendable {
    /// 바로 앱을 쓸 수 있다.
    case completed
    /// 필수 약관에 동의해야 다른 기능을 쓸 수 있다. 약관 동의 화면으로 보낸다.
    case termsAgreementRequired
}
