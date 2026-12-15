//
//  KeychainTokenStore.swift
//  Auth
//

import Foundation

/// Keychain 에 토큰을 저장하는 `TokenStore`.
///
/// 두 토큰을 JSON 하나로 묶어 generic password 항목 1개에 둔다. 접근성은 `KeychainItem` 이 정한다.
public struct KeychainTokenStore: TokenStore {
    private let item: KeychainItem

    /// - Parameter service: Keychain 항목의 서비스 이름. 보통 앱의 번들 ID.
    public init(service: String) {
        item = KeychainItem(service: service, account: Account.tokens)
    }

    public func load() async throws -> AuthTokens? {
        guard let data = try item.read() else { return nil }
        do {
            return try JSONDecoder().decode(AuthTokens.self, from: data)
        } catch {
            throw KeychainError.invalidData
        }
    }

    public func save(_ tokens: AuthTokens) async throws {
        try item.write(JSONEncoder().encode(tokens))
    }

    public func clear() async throws {
        try item.delete()
    }
}

private enum Account {
    static let tokens = "authTokens"
}
