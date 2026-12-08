//
//  SignInResult.swift
//  Domain
//

/// 로그인에 성공한 뒤 이어서 갈 곳.
public enum SignInResult: Equatable, Sendable {
    /// 바로 앱을 쓸 수 있다.
    case completed
    /// 이미 가입한 회원인데 약관이 바뀌어 다시 동의해야 한다. 다시 동의 화면으로 보내고 `TermsRepository.agree(_:)` 를 보낸다.
    /// 동의 전까지 다른 API 가 막힌다(탈퇴는 가능).
    case termsAgreementRequired
    /// 처음 온 사람이다. 서버는 아직 회원을 저장하지 않았고 세션도 없다.
    /// 약관 동의 화면을 보여 주고 `AuthRepository.signUp(with:agreements:)` 에 이 토큰을 보낸다.
    case signupRequired(SignupToken)
}
