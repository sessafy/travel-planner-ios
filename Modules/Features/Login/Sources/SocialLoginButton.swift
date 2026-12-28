//
//  SocialLoginButton.swift
//  Login
//

import DesignSystem
import SwiftUI

/// 소셜 로그인 버튼 하나. 시안보다 각 사 브랜드 가이드가 우선이다.
///
/// 세 버튼은 크기·모서리·글자 크기가 같고, 로고와 글자를 묶어 가운데에 놓는다.
/// 로고는 공식 파일, 색은 지정 색, 글자는 앱 글꼴이 아닌 시스템 글꼴이다.
/// 로고와 글자는 버튼 높이에 비례한다. 글자 크기 설정을 키우면 버튼 전체가 같은 비율로 커진다.
struct SocialLoginButton: View {
    let option: LoginOption
    let action: () -> Void

    @Environment(\.theme) private var theme
    @ScaledMetric(relativeTo: .body) private var height = Layout.height

    var body: some View {
        Button(action: action) {
            content
                // 로고 칸의 왼쪽 빈 폭을 빼야 로고와 글자가 눈에 보이는 폭으로 가운데에 온다.
                .padding(.leading, -height * Layout.logoLeadingInsetRatio)
                .foregroundStyle(theme.colors[keyPath: foreground])
                .frame(maxWidth: .infinity)
                .frame(height: height)
                .background(theme.colors[keyPath: background], in: shape)
                .overlay {
                    if option == .apple {
                        shape.strokeBorder(theme.colors.onSocialApple, lineWidth: theme.metrics.border.regular)
                    }
                }
                .contentShape(shape)
        }
        .buttonStyle(PressedOpacityStyle())
    }

    private var content: some View {
        HStack(spacing: 0) {
            Image(logo)
                .resizable()
                .scaledToFit()
                .frame(height: height * logoRatio)
                .frame(width: height * Layout.logoColumnRatio)
                .accessibilityHidden(true)
            Text(option.title)
                .font(.system(size: height * Layout.titleRatio, weight: .medium))
                .lineLimit(1)
        }
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: theme.metrics.radius.md, style: .continuous)
    }

    private var logo: AppBrandImage {
        switch option {
        case .kakao: .kakaoSymbol
        case .naver: .naverSymbol
        case .apple: .appleSignInLogo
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
        case .kakao: \.onSocialKakao
        // 네이버 초록 위 흰 글자. 표면색이 흰색이라 그대로 쓴다(앱은 라이트 고정).
        case .naver: \.surface
        case .apple: \.onSocialApple
        }
    }

    /// 버튼 높이에 대한 로고 파일 높이.
    private var logoRatio: CGFloat {
        switch option {
        case .kakao: Layout.kakaoLogoRatio
        case .naver: Layout.naverLogoRatio
        case .apple: Layout.appleLogoRatio
        }
    }

    private enum Layout {
        /// Apple 이 권장하는 기본 버튼 높이.
        static let height: CGFloat = 44
        /// 세 버튼이 같은 글자 크기를 쓴다. 카카오 가이드가 글자의 실제 높이를 버튼 높이의 1/3 까지로 제한해 그 상한에 맞췄다.
        /// Apple 시스템 버튼은 43% 지만, 가이드가 앱 디자인에 맞춘 글자 크기 조정을 허용한다.
        static let titleRatio: CGFloat = 0.38
        /// 여백을 포함한 심볼 칸. 공식 버튼의 심볼과 글자 비율을 지킨다.
        static let kakaoLogoRatio: CGFloat = 0.45
        /// 공식 버튼(높이 200)에서 로고가 60 이다.
        static let naverLogoRatio: CGFloat = 0.3
        /// Apple 가이드: 로고 파일 높이를 버튼 높이와 같게 한다.
        static let appleLogoRatio: CGFloat = 1
        /// 로고 칸 너비. Apple 로고 파일의 비율(31:44)이라 파일을 자르지 않고 꼭 맞는다.
        static let logoColumnRatio: CGFloat = 0.705
        /// 로고 칸 왼쪽 끝에서 로고까지의 빈 폭. 세 로고의 폭이 거의 같아 한 값을 쓴다.
        static let logoLeadingInsetRatio: CGFloat = 0.19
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
