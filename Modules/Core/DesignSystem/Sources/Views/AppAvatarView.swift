//
//  AppAvatarView.swift
//  DesignSystem
//

import SwiftUI

/// 원형 프로필 아바타. 지름은 호출부가 정한다.
///
/// 장식이므로 VoiceOver 에서 숨긴다. 누구의 아바타인지, 무엇을 골랐는지는 호출부가 알린다.
public struct AppAvatarView: View {
    private let avatar: AppAvatar
    private let diameter: CGFloat

    @Environment(\.theme) private var theme

    public init(avatar: AppAvatar, diameter: CGFloat) {
        self.avatar = avatar
        self.diameter = diameter
    }

    public var body: some View {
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
            // 시안 캐릭터 표에서 원 안쪽만 잘라 넣어 배경이 흰색이다.
            character.asset.swiftUIImage
                .resizable()
                .scaledToFill()
        }
    }
}

private extension AppAvatar.Character {
    /// 이 캐릭터의 이미지 에셋.
    var asset: DesignSystemImages {
        switch self {
        case .cap: DesignSystemAsset.avatarCap
        case .sun: DesignSystemAsset.avatarSun
        case .yhat: DesignSystemAsset.avatarYhat
        case .camera: DesignSystemAsset.avatarCamera
        case .boba: DesignSystemAsset.avatarBoba
        case .wink: DesignSystemAsset.avatarWink
        }
    }
}

@MainActor
private extension AppAvatar.Palette {
    /// 이 색의 토큰. `ColorTokens` 가 메인 액터에 격리돼 있어 키 경로도 메인 액터에서 만든다.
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
