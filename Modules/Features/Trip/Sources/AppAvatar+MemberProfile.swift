//
//  AppAvatar+MemberProfile.swift
//  Trip
//

import DesignSystem
import Domain

/// 서버 프로필 아이콘을 화면 아바타로 바꾼다. 12가지가 하나씩 맞는다.
///
/// My 에도 같은 대응이 있다. DesignSystem 은 Domain 을 모르고 피처끼리는 의존하지 못해 각자 둔다.
/// 대응을 바꾸면 두 곳을 함께 고친다.
extension AppAvatar {
    init(profile: MemberProfile) {
        switch profile {
        case .colorLavender: self = .color(.purple)
        case .colorSky: self = .color(.blue)
        case .colorYellow: self = .color(.yellow)
        case .colorMint: self = .color(.green)
        case .colorPeach: self = .color(.orange)
        case .colorGray: self = .color(.gray)
        case .charMomo: self = .character(.cap)
        case .charCapcap: self = .character(.sun)
        case .charBobo: self = .character(.yhat)
        case .charPupu: self = .character(.camera)
        case .charNono: self = .character(.boba)
        case .charTiti: self = .character(.wink)
        }
    }
}
