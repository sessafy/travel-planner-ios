//
//  HomeEmptyContent.swift
//  Home
//

import DesignSystem
import Navigation
import SwiftUI
import TripInterface

/// 여행이 하나도 없을 때 홈 본문(시안 86:1476).
///
/// "새 여행 만들기"는 여행 만들기를 push 한다. "초대코드로 참여하기"는 목적지가 없어 동작이 비어 있다.
struct HomeEmptyContent: View {
    let router: any Routing

    var body: some View {
        VStack(spacing: 0) {
            AppIllustrationPlaceholder()
                .frame(width: Layout.illustrationWidth, height: Layout.illustrationHeight)
            Text(String(localized: "아직 여행이 없어요", bundle: .module))
                .appText(\.titleSmall, color: \.textPrimary)
                .accessibilityAddTraits(.isHeader)
                .padding(.top, Layout.titleTopSpacing)
            Text(String(localized: "여행을 만들고 친구를 초대해\n함께 갈 곳을 정해보세요", bundle: .module))
                .appText(\.bodySmall, color: \.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.top, Layout.subtitleTopSpacing)
            VStack(spacing: Layout.buttonSpacing) {
                Button(String(localized: "새 여행 만들기", bundle: .module)) {
                    router.push(TripRoute.create)
                }
                .buttonStyle(.appPrimary(size: .large))
                Button(String(localized: "초대코드로 참여하기", bundle: .module)) {}
                    .buttonStyle(.appSecondary(size: .large))
            }
            .padding(.top, Layout.buttonsTopSpacing)
            Text(String(localized: "초대 링크를 받았다면, 앱 설치 후\n받은 링크를 한 번 더 눌러주세요", bundle: .module))
                .appText(\.caption, color: \.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.top, Layout.noticeTopSpacing)
        }
        .frame(maxWidth: .infinity)
    }

    private enum Layout {
        static let illustrationWidth: CGFloat = 170
        static let illustrationHeight: CGFloat = 123
        static let titleTopSpacing: CGFloat = 20
        static let subtitleTopSpacing: CGFloat = 8
        static let buttonsTopSpacing: CGFloat = 20
        static let buttonSpacing: CGFloat = 10
        static let noticeTopSpacing: CGFloat = 16
    }
}
