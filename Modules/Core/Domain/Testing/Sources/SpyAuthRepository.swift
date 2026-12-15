//
//  SpyAuthRepository.swift
//  DomainTesting
//

import Domain

/// 탈퇴 결과를 주입하고 탈퇴 인자를 기록하는 `AuthRepository`.
///
/// 보낸 값을 확인해야 하는 테스트가 쓴다. 나머지 메서드는 성공하고,
/// `signedInProvider()` 는 생성할 때 받은 값을, `sessionStatuses()` 는 `.signedIn` 하나를 보낸 뒤 끝난다.
public actor SpyAuthRepository: AuthRepository {
    public private(set) var withdrawnNaverAccessTokens: [String?] = []

    private let withdrawResult: Result<Void, AuthError>
    private let storedProvider: SocialProvider?
    private var isHoldingWithdrawals = false
    private var heldWithdrawals: [CheckedContinuation<Void, Never>] = []

    /// `hold()` 뒤 응답을 기다리며 멈춰 있는 탈퇴 호출 수.
    public var heldWithdrawalCount: Int {
        heldWithdrawals.count
    }

    /// - Parameter signedInProvider: 로그인할 때 보관했다고 칠 가입 경로.
    public init(withdrawResult: Result<Void, AuthError> = .success(()), signedInProvider: SocialProvider? = nil) {
        self.withdrawResult = withdrawResult
        storedProvider = signedInProvider
    }

    /// 이후 `withdraw(naverAccessToken:)` 가 `release()` 까지 응답하지 않게 한다.
    /// 탈퇴 중 상태를 확인하는 테스트가 쓴다.
    public func hold() {
        isHoldingWithdrawals = true
    }

    /// 멈춰 둔 탈퇴 호출을 모두 응답하게 하고, 이후 호출은 바로 응답한다.
    public func release() {
        isHoldingWithdrawals = false
        let held = heldWithdrawals
        heldWithdrawals = []
        held.forEach { $0.resume() }
    }

    public func signIn(with _: SocialCredential) async throws(AuthError) -> SignInResult {
        .completed
    }

    public func signUp(with _: SignupToken, agreements _: [TermsAgreement]) async throws(AuthError) {}

    public func signOut() async throws(AuthError) {}

    public func withdraw(naverAccessToken: String?) async throws(AuthError) {
        withdrawnNaverAccessTokens.append(naverAccessToken)
        if isHoldingWithdrawals {
            await withCheckedContinuation { heldWithdrawals.append($0) }
        }
        try withdrawResult.get()
    }

    public func signedInProvider() async -> SocialProvider? {
        storedProvider
    }

    public func sessionStatuses() async -> AsyncStream<SessionStatus> {
        let (stream, continuation) = AsyncStream<SessionStatus>.makeStream()
        continuation.yield(.signedIn)
        continuation.finish()
        return stream
    }
}
