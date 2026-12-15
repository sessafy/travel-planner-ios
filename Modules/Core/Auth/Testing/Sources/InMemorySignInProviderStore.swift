//
//  InMemorySignInProviderStore.swift
//  AuthTesting
//

import Auth

/// 메모리에만 가입 경로를 두는 `SignInProviderStore`. 테스트에서 Keychain 대신 쓴다.
///
/// `failsSave`·`failsLoad`·`failsClear` 면 해당 동작이 늘 `InMemorySignInProviderStore.Failure` 로 실패한다(값은 바뀌지 않는다).
public actor InMemorySignInProviderStore: SignInProviderStore {
    /// 이 저장소가 던지는 실패.
    public struct Failure: Error, Equatable {
        public init() {}
    }

    public private(set) var provider: String?
    private let failsSave: Bool
    private let failsLoad: Bool
    private let failsClear: Bool

    public init(provider: String? = nil, failsSave: Bool = false, failsLoad: Bool = false, failsClear: Bool = false) {
        self.provider = provider
        self.failsSave = failsSave
        self.failsLoad = failsLoad
        self.failsClear = failsClear
    }

    public func load() async throws -> String? {
        if failsLoad {
            throw Failure()
        }
        return provider
    }

    public func save(_ provider: String) async throws {
        if failsSave {
            throw Failure()
        }
        self.provider = provider
    }

    public func clear() async throws {
        if failsClear {
            throw Failure()
        }
        provider = nil
    }
}
