//
//  Components.Schemas.MemberResponse.ProviderPayload+Domain.swift
//  Data
//

import Domain
import Networking

/// 서버의 소셜 로그인 종류 표기를 도메인 값으로 바꾼다.
extension Components.Schemas.MemberResponse.ProviderPayload {
    func toDomain() -> SocialProvider {
        switch self {
        case .kakao:
            .kakao
        case .naver:
            .naver
        case .apple:
            .apple
        }
    }
}
