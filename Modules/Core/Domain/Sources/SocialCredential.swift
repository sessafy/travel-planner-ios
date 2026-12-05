//
//  SocialCredential.swift
//  Domain
//

/// 소셜 로그인 SDK 가 준 자격 증명. 서버 로그인 요청의 입력이다.
///
/// Apple 만 authorization code 를 함께 보낸다(회원 탈퇴 때 Apple 연결 해제에 필요하다).
/// 이 규칙을 case 별 연관값으로 강제한다.
public enum SocialCredential: Equatable, Sendable {
    /// 카카오 SDK 의 access token.
    case kakao(accessToken: String)
    /// 네이버 SDK 의 access token.
    case naver(accessToken: String)
    /// Sign in with Apple 의 identity token 과 authorization code.
    case apple(identityToken: String, authorizationCode: String)
}
