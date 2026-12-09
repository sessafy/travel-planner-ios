//
//  PreviewMemberRepository.swift
//  My
//

import Domain

/// 프리뷰용 고정 회원. 소스 타깃은 DomainTesting 에 의존하지 않아 스텁을 직접 둔다.
/// 마이의 여러 화면 프리뷰가 함께 쓴다.
struct PreviewMemberRepository: MemberRepository {
    private let member = Member(
        id: PreviewSample.id,
        nickname: MyViewState.sample.nickname,
        profile: MemberProfile(color: PreviewSample.color, character: nil),
        provider: .kakao,
        isMarketingAgreed: true
    )

    func fetchMe() async throws(MemberError) -> Member {
        member
    }

    func updateProfile(nickname _: String, profile _: MemberProfile) async throws(MemberError) -> Member {
        member
    }

    func updateMarketingAgreement(_: Bool) async throws(MemberError) -> Member {
        member
    }
}

private enum PreviewSample {
    static let id: Int64 = 1
    static let color = "PURPLE"
}
