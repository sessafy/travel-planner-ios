//
//  TripInvitationErrorView.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI

/// 초대 링크로 참여할 수 없을 때의 공통 오류(시안 86:2313). 닫기와 "홈으로" 모두 모달을 닫는다.
///
/// `onRetry` 가 있으면(연결 오류) "다시 시도" 를 함께 보인다(결정 I8).
struct TripInvitationErrorView: View {
    let error: TripInvitationError
    let router: any Routing
    var onRetry: (() -> Void)?

    var body: some View {
        AppCompletionLayout(
            title: error.title,
            titleSize: .medium,
            subtitle: error.message,
            onClose: router.dismiss,
            illustration: {
                AppIllustrationImage(.curious)
                    .frame(width: Layout.illustrationWidth, height: Layout.illustrationHeight)
            },
            content: { EmptyView() },
            actions: {
                if let onRetry {
                    VStack(spacing: Layout.actionSpacing) {
                        Button(String(localized: "다시 시도", bundle: .module), action: onRetry)
                            .buttonStyle(.appPrimary(size: .large))
                        Button(String(localized: "홈으로", bundle: .module), action: router.dismiss)
                            .buttonStyle(.appSecondary(size: .large))
                    }
                } else {
                    Button(String(localized: "홈으로", bundle: .module), action: router.dismiss)
                        .buttonStyle(.appPrimary(size: .large))
                }
            }
        )
        .toolbar(.hidden, for: .navigationBar)
    }

    private enum Layout {
        static let illustrationWidth: CGFloat = 150
        static let illustrationHeight: CGFloat = 134
        static let actionSpacing: CGFloat = 8
    }
}
