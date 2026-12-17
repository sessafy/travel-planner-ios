//
//  MemberProfile+IconPayload.swift
//  Data
//

import Domain
import Networking

/// 서버의 프로필 아이콘 이름표를 도메인 값으로 바꾼다.
/// 생성 enum 은 닫혀 있어 새 값이 오면 디코딩이 먼저 실패한다. 그래서 여기는 닫힌 switch 다.
extension Components.Schemas.ProfileResponse.IconPayload {
    func toDomain() -> MemberProfile {
        switch self {
        case .colorLavender: .colorLavender
        case .colorSky: .colorSky
        case .colorYellow: .colorYellow
        case .colorMint: .colorMint
        case .colorPeach: .colorPeach
        case .colorGray: .colorGray
        case .charMomo: .charMomo
        case .charCapcap: .charCapcap
        case .charBobo: .charBobo
        case .charPupu: .charPupu
        case .charNono: .charNono
        case .charTiti: .charTiti
        }
    }
}

/// 도메인 프로필 아이콘을 프로필 변경 요청의 이름표로 바꾼다.
extension MemberProfile {
    var updateIcon: Components.Schemas.ProfileUpdateRequest.IconPayload {
        switch self {
        case .colorLavender: .colorLavender
        case .colorSky: .colorSky
        case .colorYellow: .colorYellow
        case .colorMint: .colorMint
        case .colorPeach: .colorPeach
        case .colorGray: .colorGray
        case .charMomo: .charMomo
        case .charCapcap: .charCapcap
        case .charBobo: .charBobo
        case .charPupu: .charPupu
        case .charNono: .charNono
        case .charTiti: .charTiti
        }
    }
}
