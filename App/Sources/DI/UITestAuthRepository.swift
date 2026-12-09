//
//  UITestAuthRepository.swift
//  TravelPlanner
//

#if DEBUG
    import Domain

    /// UI 테스트가 서버 없이 로그인 흐름을 확인하도록 정해진 결과를 돌려주는 `AuthRepository`.
    ///
    /// 앱은 `*Testing` 모듈에 의존할 수 없으므로 DomainTesting 의 스텁 대신 여기 둔다. Release 에는 들어가지 않는다.
    /// 세션 상태는 메모리에만 두고 첫 값은 항상 `.signedOut` 이다. 이전 실행의 Keychain 에 영향받지 않는다.
    /// 로그인·가입하면 `.signedIn`, 로그아웃하면 `.signedOut` 을 모든 구독자에게 보낸다.
    actor UITestAuthRepository: AuthRepository {
        /// `.signupRequired` 로 답할 때 넘기는 가입 토큰.
        static let signupToken = "ui-test-signup-token"

        private let signInResult: Result<SignInResult, AuthError>
        private var status: SessionStatus = .signedOut
        private var subscribers: [AsyncStream<SessionStatus>.Continuation] = []

        init(signInResult: Result<SignInResult, AuthError>) {
            self.signInResult = signInResult
        }

        func signIn(with _: SocialCredential) async throws(AuthError) -> SignInResult {
            let result = try signInResult.get()
            switch result {
            case .completed, .termsAgreementRequired:
                // 서버처럼 재동의가 남아도 세션은 먼저 만든다.
                publish(.signedIn)
            case .signupRequired:
                break
            }
            return result
        }

        func signUp(with _: SignupToken, agreements _: [TermsAgreement]) async throws(AuthError) {
            publish(.signedIn)
        }

        func signOut() async throws(AuthError) {
            publish(.signedOut)
        }

        func withdraw(naverAccessToken _: String?) async throws(AuthError) {
            publish(.signedOut)
        }

        func sessionStatuses() async -> AsyncStream<SessionStatus> {
            let (stream, continuation) = AsyncStream<SessionStatus>.makeStream()
            continuation.yield(status)
            subscribers.append(continuation)
            return stream
        }

        private func publish(_ newStatus: SessionStatus) {
            status = newStatus
            for subscriber in subscribers {
                subscriber.yield(newStatus)
            }
        }
    }
#endif
