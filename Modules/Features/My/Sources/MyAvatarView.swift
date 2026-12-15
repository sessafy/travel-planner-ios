//
//  MyAvatarView.swift
//  My
//

import DesignSystem
import SwiftUI

/// 원형 아바타. 지름은 호출부가 정한다.
///
/// 장식이므로 VoiceOver 에서 숨긴다. 무엇을 골랐는지는 선택 행(`MyAvatarPicker`)이 라벨로 알린다.
struct MyAvatarView: View {
    let avatar: MyAvatar
    let diameter: CGFloat

    @Environment(\.theme) private var theme

    var body: some View {
        content
            .frame(width: diameter, height: diameter)
            .clipShape(Circle())
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var content: some View {
        switch avatar {
        case let .color(palette):
            Circle()
                .fill(theme.colors[keyPath: palette.colorToken])
        case let .character(character):
            // 에셋은 My 리소스 번들에 있어 Tuist 접근자로 읽는다(`Image(.avatarCap)`은 메인 번들을 찾는다).
            // 시안 캐릭터 표에서 원 안쪽만 잘라 넣어 배경이 흰색이다.
            character.asset.swiftUIImage
                .resizable()
                .scaledToFill()
        }
    }
}

extension MyAvatar.Character {
    /// 이 캐릭터의 이미지 에셋.
    var asset: MyImages {
        switch self {
        case .cap: MyAsset.avatarCap
        case .sun: MyAsset.avatarSun
        case .yhat: MyAsset.avatarYhat
        case .camera: MyAsset.avatarCamera
        case .boba: MyAsset.avatarBoba
        case .wink: MyAsset.avatarWink
        }
    }
}

@MainActor
extension MyAvatar.Palette {
    /// 이 색의 DS 토큰. `ColorTokens` 가 메인 액터에 격리돼 있어 키 경로도 메인 액터에서 만든다.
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
