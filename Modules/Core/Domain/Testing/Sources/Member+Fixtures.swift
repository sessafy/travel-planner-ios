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
        profile: .colorMint
    )
}

private enum SampleMember {
    static let id: Int64 = 7
}
