//
//  MemberRepository.swift
//  Domain
//

/// 로그인한 회원의 정보 저장소.
///
/// Domain 은 프로토콜만 선언한다. 구현은 Data 의 `RemoteMemberRepository`,
/// 테스트·데모용 스텁은 DomainTesting 의 `StubMemberRepository` 다.
/// 세션(로그인·가입·로그아웃·탈퇴)은 `AuthRepository` 가 맡고, 이 저장소는 세션을 모른다.
public protocol MemberRepository: Sendable {
    /// 내 정보를 가져온다.
    func fetchMe() async throws(MemberError) -> Member
    /// 닉네임과 프로필 아이콘을 한 번에 바꾸고 바뀐 내 정보를 돌려준다. 바꾸지 않은 값도 지금 값을 그대로 넘긴다.
    func updateProfile(nickname: String, profile: MemberProfile) async throws(MemberError) -> Member
    /// 마케팅 정보 수신 동의를 바꾸고 바뀐 내 정보를 돌려준다.
    func updateMarketingAgreement(_ agreed: Bool) async throws(MemberError) -> Member
}
