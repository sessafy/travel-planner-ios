//
//  Member+Fixtures.swift
//  DomainTesting
//

import Domain

public extension Member {
    /// 테스트·데모용 표본.
    static let sample = Member(
        id: SampleMember.id,
        nickname: "여행자1234",
        profile: MemberProfile(color: "MINT", character: nil),
        provider: .kakao,
        isMarketingAgreed: false
    )
}

private enum SampleMember {
    static let id: Int64 = 7
}
