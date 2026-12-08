//
//  TripInvitationErrorView.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI

/// 초대 링크로 참여할 수 없을 때의 공통 오류(시안 86:2313). 닫기와 "홈으로" 모두 모달을 닫는다.
struct TripInvitationErrorView: View {
    let error: TripInvitationError
    let router: any Routing

    var body: some View {
        AppCompletionLayout(
            title: error.title,
            subtitle: error.message,
            onClose: router.dismiss,
            illustration: {
                AppIllustrationPlaceholder()
                    .frame(width: Layout.illustrationWidth, height: Layout.illustrationHeight)
            },
            content: { EmptyView() },
            actions: {
                Button(String(localized: "홈으로", bundle: .module), action: router.dismiss)
                    .buttonStyle(.appPrimary(size: .large))
            }
        )
        .toolbar(.hidden, for: .navigationBar)
    }

    private enum Layout {
        static let illustrationWidth: CGFloat = 150
        static let illustrationHeight: CGFloat = 134
    }
}
