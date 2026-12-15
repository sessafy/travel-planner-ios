//
//  KeychainSignInProviderStore.swift
//  Auth
//

import Foundation

/// Keychain 에 가입 경로를 보관하는 `SignInProviderStore`.
///
/// 토큰(`KeychainTokenStore`)과 같은 서비스·접근성의 다른 항목이다. 재설치 뒤 토큰으로 세션이 복원될 때 함께 남는다.
public struct KeychainSignInProviderStore: SignInProviderStore {
    private let item: KeychainItem

    /// - Parameter service: Keychain 항목의 서비스 이름. 토큰 저장소와 같은 값(보통 앱의 번들 ID).
    public init(service: String) {
        item = KeychainItem(service: service, account: Account.signInProvider)
    }

    public func load() async throws -> String? {
        guard let data = try item.read() else { return nil }
        guard let provider = String(data: data, encoding: .utf8) else {
            throw KeychainError.invalidData
        }
        return provider
    }

    public func save(_ provider: String) async throws {
        try item.write(Data(provider.utf8))
    }

    public func clear() async throws {
        try item.delete()
    }
}

private enum Account {
    static let signInProvider = "signInProvider"
}
