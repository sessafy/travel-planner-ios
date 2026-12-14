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
/// 최종 시안에는 "초대코드로 참여하기"가 없지만 링크 없이 코드로 참여하는 길이 여기뿐이라 남긴다.
/// "새 여행 만들기"는 여행 만들기를 push 한다. "초대코드로 참여하기"는 알림에서 코드를 받아
/// 초대 화면(`TripRoute.invitation`)을 전체 화면 모달로 띄운다(딥링크와 같은 경로).
struct HomeEmptyContent: View {
    let router: any Routing

    @State private var isEnteringCode = false
    @State private var inviteCode = ""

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
                Button(String(localized: "초대코드로 참여하기", bundle: .module)) { isEnteringCode = true }
                    .buttonStyle(.appSecondary(size: .large))
            }
            .padding(.horizontal, Layout.buttonsHorizontalInset)
            .padding(.top, Layout.buttonsTopSpacing)
            Text(String(localized: "초대 링크를 받았다면, 앱 설치 후\n받은 링크를 한 번 더 눌러주세요", bundle: .module))
                .appText(\.caption, color: \.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.top, Layout.noticeTopSpacing)
        }
        .frame(maxWidth: .infinity)
        .alert(String(localized: "초대코드 입력", bundle: .module), isPresented: $isEnteringCode) {
            TextField(String(localized: "초대코드", bundle: .module), text: $inviteCode)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
            Button(String(localized: "참여", bundle: .module), action: submitInviteCode)
            Button(String(localized: "취소", bundle: .module), role: .cancel) { inviteCode = "" }
        }
    }

    /// 다듬은 코드가 있으면 초대 화면을 띄운다. 알림은 버튼을 누르면 스스로 닫힌다.
    private func submitInviteCode() {
        let code = HomeInviteCode.normalized(inviteCode)
        inviteCode = ""
        guard let code else { return }
        router.present(TripRoute.invitation(code: code), style: .fullScreenCover)
    }

    private enum Layout {
        static let illustrationWidth: CGFloat = 176
        static let illustrationHeight: CGFloat = 130
        static let titleTopSpacing: CGFloat = 24
        static let subtitleTopSpacing: CGFloat = 8
        /// 화면 여백(20)에 더해 버튼 폭을 시안의 330 으로 맞춘다.
        static let buttonsHorizontalInset: CGFloat = 10
        static let buttonsTopSpacing: CGFloat = 28
        static let buttonSpacing: CGFloat = 10
        static let noticeTopSpacing: CGFloat = 20
    }
}
