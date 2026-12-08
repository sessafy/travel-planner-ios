//
//  AuthError.swift
//  Domain
//

/// 로그인·가입·로그아웃·탈퇴에서 도메인이 구분하는 실패.
///
/// 네트워크·저장소 같은 구현 세부는 Data 가 이 값으로 변환해서 올린다.
/// Feature 는 이 타입만 보고 화면 상태를 정한다.
public enum AuthError: Error, Equatable, Sendable {
    /// 서버가 소셜 로그인 토큰을 확인하지 못했다. 소셜 로그인을 처음부터 다시 해야 한다.
    case socialAuthenticationFailed
    /// 탈퇴한 지 30일이 안 된 소셜 계정이다. 안내를 보여 주고 로그인 화면에 머문다.
    case withdrawnMember
    /// 가입용 임시 토큰이 만료(10분)됐거나 잘못됐다. 안내 후 로그인 화면으로 보낸다.
    case signupTokenExpired
    /// 이미 가입이 끝난 소셜 계정이다(가입 버튼을 두 번 누른 경우 등). 다시 로그인하면 된다.
    case alreadySignedUp
    /// 필수 약관 중 동의하지 않은 것이 있다.
    case requiredTermsNotAgreed
    /// 지금은 처리할 수 없다. (연결 실패, 서버 오류, 토큰 보관 실패 등) 다시 시도하면 된다.
    case unavailable
}
