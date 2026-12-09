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
}
