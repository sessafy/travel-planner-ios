//
//  SplashView.swift
//  Login
//

import DesignSystem
import SwiftUI

/// 앱을 켜면 잠깐 보이는 스플래시(디자인 최종 01_1.1). 일러스트 자리, 앱 이름, 슬로건.
///
/// 시안의 마스코트 일러스트는 아직 에셋이 없어 자리 표시로 둔다.
///
/// 언제 넘어갈지는 띄운 쪽(App)이 정한다. 런치 화면(`UILaunchScreen`)은 배경색만 두고
/// 글자·브랜딩은 이 뷰가 그린다(HIG). 두 배경이 모두 흰색이라 넘어갈 때 깜빡이지 않는다.
public struct SplashView: View {
    public init() {}

    @Environment(\.theme) private var theme

    public var body: some View {
        VStack(spacing: 0) {
            AppIllustrationPlaceholder()
                .frame(width: Layout.illustrationWidth, height: Layout.illustrationHeight)
            Text(String(localized: "위디", bundle: .module, comment: "앱 이름"))
                .appText(\.titleSmall, color: \.accentText)
                .padding(.top, Layout.titleTopSpacing)
            Text(String(localized: "어디 갈지는 같이, 정리는 한 번에", bundle: .module))
                .appText(\.caption, color: \.textSecondary)
                .padding(.top, Layout.sloganTopSpacing)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.colors.background.ignoresSafeArea())
        .accessibilityElement(children: .combine)
    }

    private enum Layout {
        static let illustrationWidth: CGFloat = 150
        static let illustrationHeight: CGFloat = 141
        static let titleTopSpacing: CGFloat = 18
        static let sloganTopSpacing: CGFloat = 6
    }
}

#Preview {
    SplashView()
        .theme(.standard)
}
