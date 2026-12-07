//
//  MyAvatar.swift
//  My
//

/// 프로필 아바타. 정해진 단색 6개와 캐릭터 6개 중 하나다(시안 86:2248).
///
/// 사진으로 만드는 아바타는 시안에 없어 다루지 않는다.
public enum MyAvatar: Hashable, Sendable {
    case color(Palette)
    case character(Character)

    /// 단색 아바타의 색. 실제 색은 DS 토큰(`ColorTokens.avatar*`)이 정한다.
    public enum Palette: CaseIterable, Hashable, Sendable {
        case purple
        case blue
        case yellow
        case green
        case orange
        case gray
    }

    /// 캐릭터 아바타. 실제 이미지는 cap 하나뿐이고 나머지는 자리표시자로 그린다.
    public enum Character: CaseIterable, Hashable, Sendable {
        case cap
        case sun
        case yhat
        case camera
        case boba
        case wink
    }

    /// 고를 수 있는 모든 아바타. 단색 6개 다음 캐릭터 6개 순서다.
    public static var allChoices: [MyAvatar] {
        Palette.allCases.map(MyAvatar.color) + Character.allCases.map(MyAvatar.character)
    }
}
