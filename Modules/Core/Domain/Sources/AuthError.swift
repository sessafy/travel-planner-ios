//
//  AuthError.swift
//  Domain
//

/// 로그인·로그아웃·탈퇴에서 도메인이 구분하는 실패.
///
/// 네트워크·저장소 같은 구현 세부는 Data 가 이 값으로 변환해서 올린다.
/// Feature 는 이 타입만 보고 화면 상태를 정한다.
public enum AuthError: Error, Equatable, Sendable {
    /// 서버가 소셜 로그인 토큰을 확인하지 못했다. 소셜 로그인을 처음부터 다시 해야 한다.
    case socialAuthenticationFailed
    /// 지금은 처리할 수 없다. (연결 실패, 서버 오류, 토큰 보관 실패 등) 다시 시도하면 된다.
    case unavailable
}
