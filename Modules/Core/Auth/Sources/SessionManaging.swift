//
//  SessionManaging.swift
//  Auth
//

/// 로그인·로그아웃으로 세션을 바꾸고 상태를 알린다. Data 의 `RemoteAuthRepository` 가 쓴다.
///
/// 앱의 구현은 `AuthSession` 이다. 인증 미들웨어(`AccessTokenProviding`)와 같은 인스턴스여야 한다.
public protocol SessionManaging: Sendable {
    func signIn(with tokens: AuthTokens) async throws
    func signOut() async throws
    /// 지금 세션의 refresh token. 로그인 전이거나 로그아웃·만료 뒤면 `nil` 이다.
    /// 서버 로그아웃 요청 본문에 쓴다. 토큰 저장과 세대 관리는 구현 밖으로 내지 않는다.
    func currentRefreshToken() async throws -> String?
    /// 구독마다 따로 만드는 상태 스트림. 첫 값은 현재 상태다.
    func states() async -> AsyncStream<AuthSessionState>
}
