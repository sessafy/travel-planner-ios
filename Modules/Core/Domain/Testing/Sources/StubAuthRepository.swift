//
//  StubAuthRepository.swift
//  DomainTesting
//

import Domain

/// 정해진 결과를 돌려주는 `AuthRepository`.
///
/// 테스트와 데모 앱이 함께 쓴다. 모듈마다 스텁을 새로 만들지 않는다.
/// `sessionStatuses()` 는 `statuses` 를 차례로 보낸 뒤 끝난다.
public struct StubAuthRepository: AuthRepository {
    private let signInResult: Result<SignInResult, AuthError>
    private let signUpResult: Result<Void, AuthError>
    private let signOutResult: Result<Void, AuthError>
    private let withdrawResult: Result<Void, AuthError>
    private let statuses: [SessionStatus]
    private let provider: SocialProvider?

    public init(
        signInResult: Result<SignInResult, AuthError> = .success(.completed),
        signUpResult: Result<Void, AuthError> = .success(()),
        signOutResult: Result<Void, AuthError> = .success(()),
        withdrawResult: Result<Void, AuthError> = .success(()),
        statuses: [SessionStatus] = [.signedOut],
        signedInProvider: SocialProvider? = nil
    ) {
        self.signInResult = signInResult
        self.signUpResult = signUpResult
        self.signOutResult = signOutResult
        self.withdrawResult = withdrawResult
        self.statuses = statuses
        provider = signedInProvider
    }

    public func signIn(with _: SocialCredential) async throws(AuthError) -> SignInResult {
        try signInResult.get()
    }

    public func signUp(with _: SignupToken, agreements _: [TermsAgreement]) async throws(AuthError) {
        try signUpResult.get()
    }

    public func signOut() async throws(AuthError) {
        try signOutResult.get()
    }

    public func withdraw(naverAccessToken _: String?) async throws(AuthError) {
        try withdrawResult.get()
    }

    public func signedInProvider() async -> SocialProvider? {
        provider
    }

    public func sessionStatuses() async -> AsyncStream<SessionStatus> {
        let (stream, continuation) = AsyncStream<SessionStatus>.makeStream()
        for status in statuses {
            continuation.yield(status)
        }
        continuation.finish()
        return stream
    }
}
