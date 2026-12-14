//
//  StubSocialCredentialProvider.swift
//  DomainTesting
//

import Domain

/// 제공자마다 정해진 결과를 돌려주는 `SocialCredentialProviding`.
///
/// 결과를 정하지 않은 제공자는 `.notConfigured` 를 던진다. 테스트와 데모 앱이 함께 쓴다.
public struct StubSocialCredentialProvider: SocialCredentialProviding {
    private let results: [SocialProvider: Result<SocialCredential, SocialLoginError>]

    public init(results: [SocialProvider: Result<SocialCredential, SocialLoginError>] = Self.defaultResults) {
        self.results = results
    }

    @MainActor
    public func credential(for provider: SocialProvider) async throws(SocialLoginError) -> SocialCredential {
        guard let result = results[provider] else {
            throw .notConfigured
        }
        return try result.get()
    }

    /// 보관하는 토큰이 없다.
    @MainActor
    public func clearLocalTokens() async {}

    /// 모든 제공자가 성공하는 표본 결과.
    public static let defaultResults: [SocialProvider: Result<SocialCredential, SocialLoginError>] = [
        .kakao: .success(.kakao(accessToken: SampleToken.access)),
        .naver: .success(.naver(accessToken: SampleToken.access)),
        .apple: .success(.apple(identityToken: SampleToken.identity, authorizationCode: SampleToken.code)),
    ]
}

private enum SampleToken {
    static let access = "stub-access-token"
    static let identity = "stub-identity-token"
    static let code = "stub-authorization-code"
}
