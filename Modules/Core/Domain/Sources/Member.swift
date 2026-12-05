//
//  Member.swift
//  Domain
//

/// 로그인한 회원.
///
/// 엔티티는 저장 방식(JSON, DB)을 모른다. 변환은 Data 가 맡는다.
public struct Member: Identifiable, Equatable, Sendable {
    public let id: Int64
    /// 가입할 때 서버가 자동으로 만들고, 마이페이지에서 바꿀 수 있다.
    public let nickname: String
    /// 가입한 소셜 로그인 종류.
    public let provider: SocialProvider

    public init(id: Int64, nickname: String, provider: SocialProvider) {
        self.id = id
        self.nickname = nickname
        self.provider = provider
    }
}
