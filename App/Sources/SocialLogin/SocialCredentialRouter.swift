//
//  SocialCredentialRouter.swift
//  TravelPlanner
//

import Domain

/// 제공자별 어댑터로 넘기는 `SocialCredentialProviding`. 어댑터가 없는 제공자는 `.notConfigured` 다.
///
/// 앱 키가 비어 SDK 를 초기화하지 않은 제공자는 어댑터를 넣지 않는다(`AppContainer.makeSocialLogin`).
struct SocialCredentialRouter: SocialCredentialProviding {
    private let providers: [SocialProvider: any SocialCredentialProviding]

    init(providers: [SocialProvider: any SocialCredentialProviding]) {
        self.providers = providers
    }

    @MainActor
    func credential(for provider: SocialProvider) async throws(SocialLoginError) -> SocialCredential {
        guard let adapter = providers[provider] else {
            throw .notConfigured
        }
        return try await adapter.credential(for: provider)
    }

    /// 가입 경로를 모를 수 있어(`fetchMe` 가 `.termsNotAgreed`) 등록된 모든 어댑터의 토큰을 지운다.
    @MainActor
    func clearLocalTokens() async {
        for adapter in providers.values {
            await adapter.clearLocalTokens()
        }
    }
}
