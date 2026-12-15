//
//  SignInProviderStore.swift
//  Auth
//

/// 로그인에 쓴 소셜 제공자를 기기에 보관하는 저장소.
///
/// 서버가 내 정보를 주지 않을 때(약관 미동의) 탈퇴가 가입 경로를 알아야 해서 둔다.
/// Auth 는 Domain 을 모르므로 문자열로 다룬다. 값의 뜻은 쓰는 쪽(Data)이 정한다.
/// 앱은 `KeychainSignInProviderStore` 를, 테스트는 `AuthTesting` 의 `InMemorySignInProviderStore` 를 쓴다.
public protocol SignInProviderStore: Sendable {
    /// 보관한 값. 없으면 `nil`.
    func load() async throws -> String?
    func save(_ provider: String) async throws
    /// 보관한 값을 지운다. 값이 없어도 성공한다.
    func clear() async throws
}
