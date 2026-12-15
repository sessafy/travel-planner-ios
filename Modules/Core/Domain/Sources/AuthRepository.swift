//
//  AuthRepository.swift
//  Domain
//

/// 로그인 세션 저장소.
///
/// Domain 은 프로토콜만 선언한다. 구현은 Data 의 `RemoteAuthRepository`,
/// 테스트·데모용 스텁은 DomainTesting 의 `StubAuthRepository` 다.
/// 어떤 구현을 쓸지는 App 이 정한다.
public protocol AuthRepository: Sendable {
    /// 소셜 로그인 자격 증명으로 서버에 로그인한다.
    /// 이미 가입한 회원이면 받은 토큰을 보관하고 `sessionStatuses()` 에 `.signedIn` 이 온다.
    /// 처음 온 사람이면 세션 없이 `.signupRequired` 를 돌려준다.
    func signIn(with credential: SocialCredential) async throws(AuthError) -> SignInResult
    /// 처음 온 사람의 가입을 끝낸다. 약관 동의를 함께 보내고, 받은 토큰을 보관한다.
    /// 성공하면 `sessionStatuses()` 에 `.signedIn` 이 온다.
    /// - Parameter agreements: `TermsRepository.fetchTerms()` 로 받은 모든 약관에 대한 동의 여부.
    func signUp(with token: SignupToken, agreements: [TermsAgreement]) async throws(AuthError)
    /// 서버에 로그아웃을 알리고 보관한 토큰을 지운다. 서버 호출이 실패해도 토큰은 지운다.
    /// 실패해도 `sessionStatuses()` 에는 `.signedOut` 이 온다.
    func signOut() async throws(AuthError)
    /// 회원 탈퇴. 서버가 탈퇴를 끝내야 보관한 토큰을 지우고 `sessionStatuses()` 에 `.signedOut` 이 온다.
    /// 실패하면 세션은 그대로다. 약관 동의 전이어도 부를 수 있다.
    /// - Parameter naverAccessToken: 네이버로 가입한 회원만 네이버 SDK 의 현재 access token 을 넘긴다.
    ///   서버가 네이버 연결을 끊는 데 쓴다. 카카오·Apple 은 `nil`.
    func withdraw(naverAccessToken: String?) async throws(AuthError)
    /// 지금 세션을 만든 로그인의 소셜 제공자. 로그인할 때 기기에 보관한 값이다.
    /// 내 정보를 받을 수 없을 때(약관 미동의) 탈퇴가 가입 경로를 알아내는 데 쓴다.
    /// 보관한 값이 없거나(이 값을 보관하기 전의 세션) 읽지 못하면 `nil`.
    func signedInProvider() async -> SocialProvider?
    /// 세션 상태 스트림. 첫 값은 현재 상태이고, 이후 바뀔 때마다 값이 온다.
    /// 구독마다 따로 스트림을 받는다. 구독을 끝내려면 순회하는 Task 를 취소한다.
    func sessionStatuses() async -> AsyncStream<SessionStatus>
}
