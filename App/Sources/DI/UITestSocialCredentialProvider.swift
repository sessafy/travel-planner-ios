//
//  UITestSocialCredentialProvider.swift
//  TravelPlanner
//

#if DEBUG
    import Domain

    /// UI 테스트가 소셜 SDK 없이 로그인 버튼을 누르도록 고정 자격 증명을 돌려주는 `SocialCredentialProviding`.
    ///
    /// 시뮬레이터의 Apple ID 로그인 여부와 상관없이 돈다. Release 에는 들어가지 않는다.
    struct UITestSocialCredentialProvider: SocialCredentialProviding {
        @MainActor
        func credential(for provider: SocialProvider) async throws(SocialLoginError) -> SocialCredential {
            stubCredential(for: provider)
        }

        /// 보관하는 토큰이 없다.
        @MainActor
        func clearLocalTokens() async {}

        /// 제공자마다 돌려주는 고정 자격 증명.
        func stubCredential(for provider: SocialProvider) -> SocialCredential {
            switch provider {
            case .kakao: .kakao(accessToken: StubToken.access)
            case .naver: .naver(accessToken: StubToken.access)
            case .apple: .apple(identityToken: StubToken.identity, authorizationCode: StubToken.code)
            }
        }
    }

    private enum StubToken {
        static let access = "ui-test-access-token"
        static let identity = "ui-test-identity-token"
        static let code = "ui-test-authorization-code"
    }
#endif
