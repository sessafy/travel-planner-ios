//
//  Components.Schemas.MemberResponse+Domain.swift
//  Data
//

import Domain
import Networking

/// 생성 모델을 도메인 모델로 바꾼다. 명세가 바뀌어도 여기서 흡수하고 `Member` 는 그대로 둔다.
extension Components.Schemas.MemberResponse {
    func toDomain() -> Member {
        Member(
            id: memberId,
            nickname: nickname,
            profile: profile.toDomain(),
            provider: provider.toDomain(),
            isMarketingAgreed: marketingAgreed
        )
    }
}

extension Components.Schemas.ProfileResponse {
    func toDomain() -> MemberProfile {
        MemberProfile(color: color, character: character)
    }
}
