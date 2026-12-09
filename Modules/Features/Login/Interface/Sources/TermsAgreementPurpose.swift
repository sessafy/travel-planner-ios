//
//  TermsAgreementPurpose.swift
//  LoginInterface
//

/// 약관 동의 화면을 연 이유. 동의를 어디로 보낼지 정한다.
///
/// Route 는 Hashable 값이어야 해서 ViewModel 을 넘길 수 없다. Interface 를 Domain 에 묶지 않으려
/// 가입 토큰을 원시 문자열로 들고, Login 이 Domain 의 `SignupToken` 으로 감싼다.
public enum TermsAgreementPurpose: Hashable, Sendable {
    /// 처음 온 사람의 가입. 서버 로그인이 준 가입용 임시 토큰을 함께 보낸다.
    case signUp(signupToken: String)
    /// 이미 가입한 회원이 바뀐 약관에 다시 동의한다.
    case reagreement
}
