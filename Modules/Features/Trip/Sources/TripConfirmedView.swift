//
//  TripConfirmedView.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI

/// 확정 완료 화면(시안 86:1970). 확정 확인 시트에서 전체 화면 모달로 뜬다.
///
/// 카카오톡 공유는 SDK 가 없어 동작하지 않는다. 링크 복사는 초대 화면과 같은 `TripClipboard` 로 초대 링크를 쓴다.
public struct TripConfirmedView: View {
    public init(state: TripDetailViewState, invite: TripInviteViewState, router: any Routing) {
        self.init(state: state, invite: invite, router: router, pasteboard: SystemPasteboard())
    }

    init(state: TripDetailViewState, invite: TripInviteViewState, router: any Routing, pasteboard: any TripPasteboard) {
        self.state = state
        self.invite = invite
        self.router = router
        _clipboard = State(initialValue: TripClipboard(pasteboard: pasteboard))
    }

    private let state: TripDetailViewState
    private let invite: TripInviteViewState
    private let router: any Routing

    @State private var clipboard: TripClipboard

    public var body: some View {
        AppCompletionLayout(
            title: String(localized: "여행 계획을 확정했어요", bundle: .module),
            subtitle: String(localized: "동행자는 같은 초대 링크로\n확정된 일정을 볼 수 있어요", bundle: .module),
            onClose: router.dismiss,
            illustration: {
                AppIllustrationPlaceholder()
                    .frame(width: Layout.illustrationWidth, height: Layout.illustrationHeight)
            },
            content: { summaryCard },
            actions: {
                // 카카오톡 공유는 SDK 연동 때 붙인다.
                Button {} label: {
                    Label {
                        Text(String(localized: "카카오톡으로 공유하기", bundle: .module))
                    } icon: {
                        Image(AppBrandImage.kakaoSymbol)
                    }
                }
                .buttonStyle(.appPrimary(size: .large))
                Button(String(localized: "링크 복사", bundle: .module)) { clipboard.copy(invite.inviteLink) }
                    .buttonStyle(.appSecondary(size: .large))
                Button(String(localized: "확정 일정 보기", bundle: .module), action: router.dismiss)
                    .buttonStyle(.appTextButton)
            }
        )
        .toolbar(.hidden, for: .navigationBar)
        .copyFeedback(clipboard)
    }

    private var summaryCard: some View {
        AppSummaryCard {
            Text(state.title)
                .appText(\.bodyMediumStrong, color: \.textPrimary)
            Text(TripConfirmedSummary.tripText(for: state))
                .appText(\.bodySmall, color: \.textBody)
            Text(TripConfirmedSummary.memberText(memberCount: state.members.count, capacity: state.capacity))
                .appText(\.bodySmall, color: \.textBody)
        }
        .multilineTextAlignment(.leading)
    }

    private enum Layout {
        static let illustrationWidth: CGFloat = 130
        static let illustrationHeight: CGFloat = 119
    }
}
