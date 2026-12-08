//
//  SignupToken.swift
//  Domain
//

/// 처음 온 사람에게 로그인 응답이 주는 가입용 임시 토큰. 10분 뒤 만료된다.
///
/// 세션 토큰이 아니라 가입 요청에만 쓴다. 보관하지 않고 가입 화면 동안만 들고 있는다.
public struct SignupToken: Equatable, Sendable {
    public let rawValue: String

    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }
}
