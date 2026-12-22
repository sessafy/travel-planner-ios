//
//  AppAvatar+MemberProfile.swift
//  My
//

import DesignSystem
import Domain

/// 서버 프로필 아이콘과 화면 아바타 사이의 대응표. 12가지가 하나씩 맞는다.
///
/// 캐릭터는 시안 캐릭터 표의 순서(모모·캡캡·보보·푸푸·노노·티티)로 `AppAvatar.Character` 의 case 순서와 맞춘다.
extension AppAvatar {
    /// 서버 프로필을 화면 아바타로 바꾼다.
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

    /// 화면 아바타를 서버에 보낼 프로필로 바꾼다.
    var memberProfile: MemberProfile {
        switch self {
        case let .color(palette):
            switch palette {
            case .purple: .colorLavender
            case .blue: .colorSky
            case .yellow: .colorYellow
            case .green: .colorMint
            case .orange: .colorPeach
            case .gray: .colorGray
            }
        case let .character(character):
            switch character {
            case .cap: .charMomo
            case .sun: .charCapcap
            case .yhat: .charBobo
            case .camera: .charPupu
            case .boba: .charNono
            case .wink: .charTiti
            }
        }
    }
}
