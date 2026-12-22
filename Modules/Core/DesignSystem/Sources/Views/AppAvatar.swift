//
//  AppAvatar.swift
//  DesignSystem
//

/// 프로필 아바타. 정해진 단색 6개와 캐릭터 6개 중 하나다(시안 86:2248).
///
/// 사진으로 만드는 아바타는 시안에 없어 다루지 않는다.
/// 서버 프로필 아이콘과의 대응은 Domain 을 아는 각 피처가 맡는다.
/// 피처의 `Sendable` 상태 값에 담기므로 모듈 기본 격리(MainActor)에서 뺀다.
public nonisolated enum AppAvatar: Hashable, Sendable {
    case color(Palette)
    case character(Character)

    /// 단색 아바타의 색. 실제 색은 토큰(`ColorTokens.avatar*`)이 정한다.
    public nonisolated enum Palette: CaseIterable, Hashable, Sendable {
        case purple
        case blue
        case yellow
        case green
        case orange
        case gray
    }

    /// 캐릭터 아바타. 시안 캐릭터 표의 순서(모모·캡캡·보보·푸푸·노노·티티)와 같다.
    public nonisolated enum Character: CaseIterable, Hashable, Sendable {
        case cap
        case sun
        case yhat
        case camera
        case boba
        case wink
    }

    /// 고를 수 있는 모든 아바타. 단색 6개 다음 캐릭터 6개 순서다.
    public static var allChoices: [AppAvatar] {
        Palette.allCases.map(AppAvatar.color) + Character.allCases.map(AppAvatar.character)
    }
}
