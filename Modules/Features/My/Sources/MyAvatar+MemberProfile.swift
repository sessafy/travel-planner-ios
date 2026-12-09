//
//  MyAvatar+MemberProfile.swift
//  My
//

import Domain

/// 서버 프로필(색·캐릭터 이름표)과 화면 아바타 사이의 임시 대응표.
///
/// 서버 명세의 이름표 목록이 "[변경 가능]" 이라 case 이름의 대문자를 임시로 쓴다.
/// 목록이 확정되면 `ServerLabel` 표만 바꾼다.
extension MyAvatar {
    /// 서버 프로필을 화면 아바타로 바꾼다.
    ///
    /// 캐릭터가 있으면 캐릭터 아바타, 없으면 단색 아바타다.
    /// 모르는 색은 `.purple`, 모르는 캐릭터는 색에 대응하는 단색으로 보인다.
    init(profile: MemberProfile) {
        let palette = ServerLabel.palette(for: profile.color) ?? .purple
        guard let label = profile.character else {
            self = .color(palette)
            return
        }
        if let character = ServerLabel.character(for: label) {
            self = .character(character)
        } else {
            self = .color(palette)
        }
    }

    /// 화면 아바타를 서버에 보낼 프로필로 바꾼다.
    ///
    /// 캐릭터는 색을 고르지 않으므로 지금 색을 그대로 보낸다(명세: 바꾸지 않은 값도 지금 값 그대로).
    /// 단색이면 `character` 는 `nil` 이다.
    func memberProfile(keepingColorOf current: MemberProfile) -> MemberProfile {
        switch self {
        case let .color(palette):
            MemberProfile(color: ServerLabel.label(for: palette), character: nil)
        case let .character(character):
            MemberProfile(color: current.color, character: ServerLabel.label(for: character))
        }
    }
}

/// 서버 이름표 문자열. 임시 값이다(case 이름의 대문자).
private enum ServerLabel {
    static func label(for palette: MyAvatar.Palette) -> String {
        switch palette {
        case .purple: "PURPLE"
        case .blue: "BLUE"
        case .yellow: "YELLOW"
        case .green: "GREEN"
        case .orange: "ORANGE"
        case .gray: "GRAY"
        }
    }

    static func label(for character: MyAvatar.Character) -> String {
        switch character {
        case .cap: "CAP"
        case .sun: "SUN"
        case .yhat: "YHAT"
        case .camera: "CAMERA"
        case .boba: "BOBA"
        case .wink: "WINK"
        }
    }

    static func palette(for label: String) -> MyAvatar.Palette? {
        MyAvatar.Palette.allCases.first { Self.label(for: $0) == label }
    }

    static func character(for label: String) -> MyAvatar.Character? {
        MyAvatar.Character.allCases.first { Self.label(for: $0) == label }
    }
}
