//
//  SocialCredential+LoginRequest.swift
//  Data
//

import Domain
import Networking

/// 도메인 자격 증명을 생성 요청 모델로 바꾼다. 서버의 provider 표기는 여기서만 안다.
extension SocialCredential {
    var loginRequest: Components.Schemas.LoginRequest {
        switch self {
        case let .kakao(accessToken):
            .init(authorizationCode: nil, provider: .kakao, token: accessToken)
        case let .naver(accessToken):
            .init(authorizationCode: nil, provider: .naver, token: accessToken)
        case let .apple(identityToken, authorizationCode):
            .init(authorizationCode: authorizationCode, provider: .apple, token: identityToken)
        }
    }
}
