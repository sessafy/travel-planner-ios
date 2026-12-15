//
//  TripAvatarColor.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 멤버 아바타의 단색. 서버 프로필의 색 이름표에서 고른다(시안 4.1 반응 현황).
///
/// 서버 이름표 목록은 명세에서 아직 "[변경 가능]" 이라 마이 화면(`MyAvatar+MemberProfile`)과 같은 임시 표
/// (case 이름의 대문자)를 쓴다. 캐릭터 이미지는 Trip 번들에 없어 캐릭터를 고른 멤버도 단색으로 그린다.
public enum TripAvatarColor: CaseIterable, Hashable, Sendable {
    case purple
    case blue
    case yellow
    case green
    case orange
    case gray

    /// 서버 색 이름표로 고른다. 모르는 이름표는 `.purple`.
    init(serverLabel: String) {
        self = Self.allCases.first { $0.serverLabel == serverLabel } ?? .purple
    }

    private var serverLabel: String {
        switch self {
        case .purple: "PURPLE"
        case .blue: "BLUE"
        case .yellow: "YELLOW"
        case .green: "GREEN"
        case .orange: "ORANGE"
        case .gray: "GRAY"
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
