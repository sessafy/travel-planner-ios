//
//  TripAvatarColor.swift
//  Trip
//

import DesignSystem
import Domain
import SwiftUI

/// 멤버 아바타의 단색. 서버 프로필 아이콘에서 고른다(시안 4.1 반응 현황).
///
/// 캐릭터 이미지는 Trip 번들에 없다. 캐릭터 아이콘에는 색이 없어(명세: 아이콘 12가지 중 하나) 기본 색(`.purple`)으로 그린다.
public enum TripAvatarColor: CaseIterable, Hashable, Sendable {
    case purple
    case blue
    case yellow
    case green
    case orange
    case gray

    /// 서버 프로필 아이콘으로 고른다. 단색은 같은 색, 캐릭터는 `.purple`.
    init(profile: MemberProfile) {
        switch profile {
        case .colorLavender: self = .purple
        case .colorSky: self = .blue
        case .colorYellow: self = .yellow
        case .colorMint: self = .green
        case .colorPeach: self = .orange
        case .colorGray: self = .gray
        case .charMomo, .charCapcap, .charBobo, .charPupu, .charNono, .charTiti: self = .purple
        }
    }
}

@MainActor
extension TripAvatarColor {
    /// 이 색의 DS 토큰.
    var colorToken: KeyPath<ColorTokens, Color> {
        switch self {
        case .purple: \.avatarPurple
        case .blue: \.avatarBlue
        case .yellow: \.avatarYellow
        case .green: \.avatarGreen
        case .orange: \.avatarOrange
        case .gray: \.avatarGray
        }
    }
}
