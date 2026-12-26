//
//  ReviewAuthRepository.swift
//  Domain
//

/// 앱스토어 심사자의 아이디·비밀번호 로그인.
///
/// 일반 사용자의 로그인(`AuthRepository`)과 섞이지 않게 따로 둔다. 만들어진 세션은 같아서
/// 로그아웃·탈퇴·세션 상태는 `AuthRepository` 가 맡는다. 구현은 Data 의 `RemoteAuthRepository` 다.
public protocol ReviewAuthRepository: Sendable {
    /// 심사용 계정으로 로그인한다. 가입·약관 단계가 없어 성공하면 바로 앱을 쓴다.
    /// 받은 토큰을 보관하고 `AuthRepository.sessionStatuses()` 에 `.signedIn` 이 온다.
    func signInForReview(loginID: String, password: String) async throws(ReviewSignInError)
}
