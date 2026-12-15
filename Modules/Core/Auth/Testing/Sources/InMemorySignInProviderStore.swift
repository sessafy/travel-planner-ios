//
//  InMemorySignInProviderStore.swift
//  AuthTesting
//

import Auth

/// 메모리에만 가입 경로를 두는 `SignInProviderStore`. 테스트에서 Keychain 대신 쓴다.
public actor InMemorySignInProviderStore: SignInProviderStore {
    public private(set) var provider: String?

    public init(provider: String? = nil) {
        self.provider = provider
    }

    public func load() async throws -> String? {
        provider
    }

    public func save(_ provider: String) async throws {
        self.provider = provider
    }

    public func clear() async throws {
        provider = nil
    }
}
