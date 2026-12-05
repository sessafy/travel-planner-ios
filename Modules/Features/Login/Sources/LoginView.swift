//
//  LoginView.swift
//  Login
//

import DesignSystem
import SwiftUI

/// 로그인 화면. 소셜 로그인 버튼을 누르면 `onSelect`로 선택지를 알린다.
///
/// 인증은 하지 않는다. 무엇을 할지는 화면을 띄운 쪽(App)이 정한다.
/// 버튼은 아래에 붙고 위 콘텐츠와 일러스트는 남는 높이를 나눠 갖는다.
/// 화면이 작아 다 들어가지 않으면 스크롤된다.
public struct LoginView: View {
    public init(onSelect: @escaping (LoginOption) -> Void) {
        self.onSelect = onSelect
    }

    private let onSelect: (LoginOption) -> Void

    @Environment(\.theme) private var theme

    public var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    header
                    Spacer(minLength: Layout.minimumGap)
                    AppIllustrationPlaceholder()
                        .frame(width: Layout.illustrationWidth, height: Layout.illustrationHeight)
                    Spacer(minLength: Layout.minimumGap)
                    buttons
                    terms
                        .padding(.top, Layout.termsTopSpacing)
                        .padding(.bottom, Layout.termsBottomSpacing)
                }
                .padding(.horizontal, Layout.horizontalPadding)
                .frame(minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(theme.colors.background.ignoresSafeArea())
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            AppTag(text: String(localized: "함께 쓰는 여행 플래너", bundle: .module), shape: .capsule)
            Text(String(localized: "어디 갈지는 같이,\n정리는 한 번에.", bundle: .module))
                .appText(\.display, color: \.textPrimary)
                .padding(.top, Layout.headlineTopSpacing)
                .accessibilityAddTraits(.isHeader)
            Text(String(localized: "후보를 모으고 반응을 보고, 일정을 확정해요.", bundle: .module))
                .appText(\.bodySmall, color: \.textSecondary)
                .padding(.top, Layout.subtitleTopSpacing)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, Layout.topPadding)
    }

    private var buttons: some View {
        VStack(spacing: Layout.buttonSpacing) {
            ForEach(LoginOption.allCases, id: \.self) { option in
                SocialLoginButton(option: option) { onSelect(option) }
            }
        }
    }

    /// "이용약관"과 "개인정보처리방침"만 진하게 칠한 한 줄. 링크 동작은 아직 없다.
    private var terms: some View {
        let termsOfService = String(localized: "이용약관", bundle: .module)
        let privacyPolicy = String(localized: "개인정보처리방침", bundle: .module)
        var sentence = AttributedString(
            String(localized: "시작하면 \(termsOfService)과 \(privacyPolicy)에 동의하게 돼요", bundle: .module)
        )
        for highlighted in [termsOfService, privacyPolicy] {
            if let range = sentence.range(of: highlighted) {
                sentence[range].foregroundColor = theme.colors.textPrimary
            }
        }

        return Text(sentence)
            .appText(\.micro, color: \.textSecondary)
            .multilineTextAlignment(.center)
    }

    private enum Layout {
        static let horizontalPadding: CGFloat = 28
        /// 안전 영역 위에서 태그까지. 시안(상태 표시줄 47 아래 61).
        static let topPadding: CGFloat = 61
        static let headlineTopSpacing: CGFloat = 11
        static let subtitleTopSpacing: CGFloat = 13
        static let illustrationWidth: CGFloat = 190
        static let illustrationHeight: CGFloat = 179
        /// 작은 화면에서도 일러스트 위아래에 남기는 최소 간격.
        static let minimumGap: CGFloat = 24
        static let buttonSpacing: CGFloat = 10
        static let termsTopSpacing: CGFloat = 20
        static let termsBottomSpacing: CGFloat = 2
    }
}

#Preview {
    LoginView { _ in }
        .theme(.standard)
}
