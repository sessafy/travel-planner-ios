//
//  Member.swift
//  Domain
//

/// 로그인한 회원.
///
/// 엔티티는 저장 방식(JSON, DB)을 모른다. 변환은 Data 가 맡는다.
public struct Member: Identifiable, Equatable, Sendable {
    /// 여행 멤버 목록, 반응 등에서 "나" 를 찾을 때 비교에 쓴다.
    public let id: Int64
    /// 가입할 때 서버가 자동으로 만들고, 프로필 변경에서 바꿀 수 있다.
    public let nickname: String
    public let profile: MemberProfile
    /// 가입한 소셜 로그인 종류. 본인에게만 보여 준다.
    public let provider: SocialProvider
    /// 마케팅 정보 수신 동의 여부. 마이페이지 토글에 쓴다.
    public let isMarketingAgreed: Bool

    public init(id: Int64, nickname: String, profile: MemberProfile, provider: SocialProvider, isMarketingAgreed: Bool) {
        self.id = id
        self.nickname = nickname
        self.profile = profile
        self.provider = provider
        self.isMarketingAgreed = isMarketingAgreed
    }
}
