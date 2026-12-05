//
//  SocialLoginButton.swift
//  Login
//

import DesignSystem
import SwiftUI

/// 소셜 로그인 버튼 하나. 제공자마다 배경·글자·앞 기호가 다르다.
///
/// 시안대로 그린다. 각 사 브랜드 가이드(로고, Apple 로고 등)는 실제 인증을 붙일 때 맞춘다.
struct SocialLoginButton: View {
    let option: LoginOption
    let action: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        Button(action: action) {
            HStack(spacing: Layout.symbolSpacing) {
                symbol
                Text(option.title)
            }
            .appText(\.bodyMediumStrong)
            .foregroundStyle(theme.colors[keyPath: foreground])
            .frame(maxWidth: .infinity, minHeight: Layout.height)
            .background(theme.colors[keyPath: background], in: shape)
            .overlay {
                if let border {
                    shape.strokeBorder(theme.colors[keyPath: border], lineWidth: theme.metrics.border.regular)
                }
            }
            .contentShape(shape)
        }
        .buttonStyle(PressedOpacityStyle())
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: theme.metrics.radius.md, style: .continuous)
    }

    @ViewBuilder
    private var symbol: some View {
        switch option {
        case .kakao:
            Image(.kakaoSymbol)
                .resizable()
                .frame(width: Layout.symbolSize, height: Layout.symbolSize)
                .accessibilityHidden(true)
        case .naver:
            Text(String(localized: "N", bundle: .module, comment: "네이버 로고 대신 쓰는 글자"))
                .accessibilityHidden(true)
        case .apple:
            EmptyView()
        }
    }

    private var background: KeyPath<ColorTokens, Color> {
        switch option {
        case .kakao: \.socialKakao
        case .naver: \.socialNaver
        case .apple: \.surface
        }
    }

    private var foreground: KeyPath<ColorTokens, Color> {
        switch option {
        case .kakao, .apple: \.textPrimary
        // 네이버 초록 위 흰 글자. 표면색이 흰색이라 그대로 쓴다(앱은 라이트 고정).
        case .naver: \.surface
        }
    }

    private var border: KeyPath<ColorTokens, Color>? {
        option == .apple ? \.textPrimary : nil
    }

    private enum Layout {
        static let height: CGFloat = 52
        static let symbolSize: CGFloat = 18
        static let symbolSpacing: CGFloat = 8
    }
}

/// 눌렀을 때 살짝 흐려지는 스타일. 버튼 모양은 라벨이 그린다.
private struct PressedOpacityStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? Self.pressedOpacity : 1)
    }

    private static let pressedOpacity = 0.7
}
