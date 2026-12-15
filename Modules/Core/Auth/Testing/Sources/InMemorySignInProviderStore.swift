//
//  InMemorySignInProviderStore.swift
//  AuthTesting
//

import Auth
import Security

/// 메모리에만 가입 경로를 두는 `SignInProviderStore`. 테스트에서 Keychain 대신 쓴다.
///
/// `failsSave`·`failsLoad`·`failsClear` 면 해당 동작이 늘 `failureStatus` 의 `KeychainError.unexpectedStatus` 로 실패한다
/// (값은 바뀌지 않는다). 실제 Keychain 저장소와 같은 에러라 보고 형식까지 확인할 수 있다.
public actor InMemorySignInProviderStore: SignInProviderStore {
    /// 실패할 때 던지는 OSStatus. `errSecInteractionNotAllowed`(잠긴 기기에서 읽기)를 흉내 낸다.
    public static let failureStatus: OSStatus = -25308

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
            throw KeychainError.unexpectedStatus(Self.failureStatus)
        }
        return provider
    }

    public func save(_ provider: String) async throws {
        if failsSave {
            throw KeychainError.unexpectedStatus(Self.failureStatus)
        }
        self.provider = provider
    }

    public func clear() async throws {
        if failsClear {
            throw KeychainError.unexpectedStatus(Self.failureStatus)
        }
        provider = nil
    }
}
