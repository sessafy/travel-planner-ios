//
//  HomeEmptyContent.swift
//  Home
//

import DesignSystem
import Navigation
import SwiftUI
import TripInterface

/// 여행이 하나도 없을 때 홈 본문(시안 05_2.1).
///
/// "새 여행 만들기"는 여행 만들기를 push 한다. 초대는 링크로만 들어오므로 아래에 링크 안내만 둔다.
struct HomeEmptyContent: View {
    let router: any Routing

    var body: some View {
        VStack(spacing: 0) {
            AppIllustrationImage(.sleeping)
                .frame(width: Layout.illustrationWidth, height: Layout.illustrationHeight)
            Text(String(localized: "아직 여행이 없어요", bundle: .module))
                .appText(\.titleSmall, color: \.textPrimary)
                .accessibilityAddTraits(.isHeader)
                .padding(.top, Layout.titleTopSpacing)
            Text(String(localized: "여행을 만들고 친구를 초대해\n함께 갈 곳을 정해보세요", bundle: .module))
                .appText(\.bodySmall, color: \.textSecondary)
                .multilineTextAlignment(.center)
                // 아래 안내 문구와 같은 이유로, 말줄임 대신 줄바꿈해 높이를 늘린다.
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Layout.subtitleTopSpacing)
            Button(String(localized: "새 여행 만들기", bundle: .module)) {
                router.push(TripRoute.create)
            }
            .buttonStyle(.appPrimary(size: .large))
            .padding(.horizontal, Layout.buttonsHorizontalInset)
            .padding(.top, Layout.buttonsTopSpacing)
            Text(String(localized: "초대 링크를 받았다면, 앱 설치 후\n받은 링크를 한 번 더 눌러주세요", bundle: .module))
                .appText(\.caption, color: \.textSecondary)
                .multilineTextAlignment(.center)
                // 스크롤 안 Spacer 사이에서 높이가 눌려 말줄임되지 않도록, 넘치는 줄은 줄바꿈해 높이를 늘린다.
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Layout.noticeTopSpacing)
        }
        .frame(maxWidth: .infinity)
    }

    private enum Layout {
        static let illustrationWidth: CGFloat = 176
        static let illustrationHeight: CGFloat = 130
        static let titleTopSpacing: CGFloat = 24
        static let subtitleTopSpacing: CGFloat = 8
        /// 화면 여백(20)에 더해 버튼 폭을 시안의 330 으로 맞춘다.
        static let buttonsHorizontalInset: CGFloat = 10
        static let buttonsTopSpacing: CGFloat = 28
        static let noticeTopSpacing: CGFloat = 20
    }
}
