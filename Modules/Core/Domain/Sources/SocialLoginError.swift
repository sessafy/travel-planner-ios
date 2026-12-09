//
//  SocialLoginError.swift
//  Domain
//

/// 소셜 SDK 에서 자격 증명을 받지 못한 이유.
public enum SocialLoginError: Error, Equatable, Sendable {
    /// 사용자가 소셜 로그인을 그만뒀다. 안내 없이 로그인 화면에 머문다.
    case cancelled
    /// 이 제공자의 앱 키가 비어 있어 SDK 를 쓸 수 없다. 개발 중 설정 누락이다.
    case notConfigured
    /// SDK 가 실패했거나 토큰을 주지 않았다. 다시 시도하면 된다.
    case failed
}
