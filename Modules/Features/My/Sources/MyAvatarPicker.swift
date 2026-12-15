//
//  MyAvatarPicker.swift
//  My
//

import DesignSystem
import SwiftUI

/// "단색" 6칸과 "캐릭터" 6칸으로 아바타를 고르는 행 묶음(시안 37_8.2).
///
/// 시안에는 칸 위의 선택 표시가 없다. 고른 아바타는 화면 위 큰 아바타로 보이고, VoiceOver 에는 선택됨으로 알린다.
struct MyAvatarPicker: View {
    @Binding var selection: MyAvatar

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: Layout.groupSpacing) {
            group(
                title: String(localized: "단색", bundle: .module),
                choices: MyAvatar.Palette.allCases.map(MyAvatar.color)
            )
            group(
                title: String(localized: "캐릭터", bundle: .module),
                choices: MyAvatar.Character.allCases.map(MyAvatar.character)
            )
        }
        // 칸마다 두면 이전 칸과 새 칸이 함께 울린다. 선택 값 하나에 걸어 한 번만 울린다.
        .sensoryFeedback(.selection, trigger: selection)
    }

    private func group(title: String, choices: [MyAvatar]) -> some View {
        VStack(alignment: .leading, spacing: Layout.titleSpacing) {
            Text(title)
                .appText(\.caption, color: \.textSecondary)
            // 첫 칸은 앞 끝에, 마지막 칸은 뒤 끝에 붙고 사이 간격은 같게 나눈다.
            HStack(spacing: 0) {
                ForEach(Array(choices.enumerated()), id: \.element) { index, avatar in
                    if index > 0 {
                        Spacer(minLength: Layout.minimumSpacing)
                    }
                    cell(for: avatar)
                }
            }
        }
    }

    private func cell(for avatar: MyAvatar) -> some View {
        let isSelected = selection == avatar
        return Button {
            selection = avatar
        } label: {
            MyAvatarView(avatar: avatar, diameter: Layout.diameter)
                .overlay {
                    // 캐릭터는 흰 바탕 그림이라 옅은 테두리로 칸을 구분한다. 단색은 테두리가 없다(시안).
                    if case .character = avatar {
                        Circle()
                            .strokeBorder(theme.colors.borderStrong, lineWidth: theme.metrics.border.regular)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(avatar.accessibilityName)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private enum Layout {
        static let diameter: CGFloat = 48
        static let minimumSpacing: CGFloat = 4
        static let titleSpacing: CGFloat = 10
        static let groupSpacing: CGFloat = 16
    }
}

private extension MyAvatar {
    var accessibilityName: String {
        switch self {
        case let .color(palette):
            switch palette {
            case .purple: String(localized: "보라", bundle: .module)
            case .blue: String(localized: "파랑", bundle: .module)
            case .yellow: String(localized: "노랑", bundle: .module)
            case .green: String(localized: "초록", bundle: .module)
            case .orange: String(localized: "주황", bundle: .module)
            case .gray: String(localized: "회색", bundle: .module)
            }
        case let .character(character):
            switch character {
            case .cap: String(localized: "모자 캐릭터", bundle: .module)
            case .sun: String(localized: "해 캐릭터", bundle: .module)
            case .yhat: String(localized: "노란 모자 캐릭터", bundle: .module)
            case .camera: String(localized: "카메라 캐릭터", bundle: .module)
            case .boba: String(localized: "버블티 캐릭터", bundle: .module)
            case .wink: String(localized: "윙크 캐릭터", bundle: .module)
            }
        }
    }
}
