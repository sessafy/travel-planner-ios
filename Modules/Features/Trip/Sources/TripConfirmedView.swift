//
//  TripConfirmedView.swift
//  Trip
//

import DesignSystem
import Domain
import Navigation
import SwiftUI

/// 확정 완료 화면(시안 86:1970). 확정 팝업을 닫고 상세 위에 push 된다. X 는 홈으로, "확정 일정 보기"는 상세로 돌아간다.
///
/// 요약과 초대 링크는 `TripConfirmedViewModel` 이 서버의 여행·일정에서 만든다(결정 S9).
/// 카카오톡 공유는 App 이 주입한 `sharer` 로 보낸다. 링크 복사는 초대 화면과 같은 `TripClipboard` 로 초대 링크를 쓴다.
public struct TripConfirmedView: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다.
    /// - Parameter sharer: 카카오톡 공유. App 이 카카오 SDK 어댑터를 넘긴다.
    public init(viewModel: TripConfirmedViewModel, router: any Routing, sharer: any TripKakaoSharing) {
        self.init(viewModel: viewModel, router: router, sharer: sharer, pasteboard: SystemPasteboard())
    }

    init(
        viewModel: TripConfirmedViewModel,
        router: any Routing,
        sharer: any TripKakaoSharing,
        pasteboard: any TripPasteboard
    ) {
        _viewModel = State(initialValue: viewModel)
        self.router = router
        _clipboard = State(initialValue: TripClipboard(pasteboard: pasteboard))
        _kakaoShare = State(initialValue: TripKakaoShare(sharer: sharer))
    }

    @State private var viewModel: TripConfirmedViewModel
    private let router: any Routing

    @State private var clipboard: TripClipboard
    @State private var kakaoShare: TripKakaoShare

    public var body: some View {
        content
            .toolbar(.hidden, for: .navigationBar)
            .navigationBarBackButtonHidden()
            .task { await viewModel.load() }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .loading:
            TripModalLoadingView(onClose: close)
        case .loaded:
            if let trip = viewModel.trip, let invite = viewModel.invite {
                loadedBody(trip: trip, invite: invite)
            }
        case let .failed(error):
            failureBody(error)
        }
    }

    private func loadedBody(trip: TripDetailViewState, invite: TripInviteViewState) -> some View {
        AppCompletionLayout(
            title: String(localized: "여행 계획을 확정했어요", bundle: .module),
            subtitle: String(localized: "동행자는 같은 초대 링크로\n확정된 일정을 볼 수 있어요", bundle: .module),
            onClose: close,
            illustration: {
                AppIllustrationImage(.boba)
                    .frame(width: Layout.illustrationWidth, height: Layout.illustrationHeight)
            },
            content: { summaryCard(trip) },
            actions: {
                TripKakaoButton(
                    title: String(localized: "카카오톡으로 공유하기", bundle: .module),
                    share: kakaoShare,
                    message: .confirmedSchedule(trip: trip, invite: invite)
                )
                Button(String(localized: "링크 복사", bundle: .module)) { clipboard.copy(invite.inviteLink) }
                    .buttonStyle(.appSecondary(size: .large))
                Button(String(localized: "확정 일정 보기", bundle: .module), action: router.pop)
                    .buttonStyle(.appTextButton(role: .secondary))
            }
        )
        .copyFeedback(clipboard)
        .kakaoShareFailureToast(kakaoShare, clipboard: clipboard)
    }

    /// 읽기 실패. 없는 여행이 아니면 다시 시도할 수 있다. 확정은 이미 끝났으므로 상세로 돌아가도 된다.
    private func failureBody(_ error: TripError) -> some View {
        VStack(spacing: Layout.failureSpacing) {
            Text(error.message)
                .appText(\.bodyMedium, color: \.textPrimary)
                .multilineTextAlignment(.center)
            if viewModel.canRetry {
                Button(String(localized: "다시 시도", bundle: .module)) {
                    Task { await viewModel.load() }
                }
                .buttonStyle(.appPrimary(size: .large))
            }
            Button(String(localized: "닫기", bundle: .module), action: router.pop)
                .buttonStyle(.appSecondary(size: .large))
        }
        .padding(.horizontal, Layout.failureHorizontalPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func summaryCard(_ state: TripDetailViewState) -> some View {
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

    /// X 는 홈(탭 루트)으로 돌아간다. 초대 화면(`TripInviteView`)의 X 와 같다.
    private func close() {
        router.popToRoot()
    }

    private enum Layout {
        static let illustrationWidth: CGFloat = 130
        static let illustrationHeight: CGFloat = 119
        static let failureSpacing: CGFloat = 16
        static let failureHorizontalPadding: CGFloat = 20
    }
}
