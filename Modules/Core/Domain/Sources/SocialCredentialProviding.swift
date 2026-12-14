//
//  SocialCredentialProviding.swift
//  Domain
//

/// 소셜 SDK 로 로그인해 서버에 보낼 자격 증명을 받는다.
///
/// SDK 를 아는 구현은 App 에 둔다. 모듈은 외부 SDK 를 모른다.
/// SDK 가 화면을 띄우므로 메인 액터에서 부른다.
public protocol SocialCredentialProviding: Sendable {
    @MainActor
    func credential(for provider: SocialProvider) async throws(SocialLoginError) -> SocialCredential

    /// 탈퇴 뒤 이 기기의 SDK 토큰을 지운다. 실패해도 알리지 않는다. 서버 연결 해제는 하지 않는다.
    @MainActor
    func clearLocalTokens() async
}
