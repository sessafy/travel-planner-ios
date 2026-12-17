//
//  TripScheduleSharePopup.swift
//  Trip
//

import DesignSystem
import Domain
import Navigation
import SwiftUI

/// 확정된 일정 공유 팝업(디자인 최종 5.8). 확정된 여행의 일정 탭 "일정 공유하기"에서 뜬다.
///
/// 받은 사람은 같은 초대 링크로 참여해 확정된 일정을 본다. 요약과 링크는 확정 완료 화면과 같은
/// `TripConfirmedViewModel` 이 만든다. 카카오톡 공유는 App 이 주입한 `sharer` 로 보낸다.
public struct TripScheduleSharePopup: View {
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

    @Environment(\.theme) private var theme

    public var body: some View {
        VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
            TripPopupHeader(
                title: String(localized: "확정된 일정 공유하기", bundle: .module),
                message: String(localized: "받은 사람은 참여하면 확정된 일정을 볼 수 있어요.", bundle: .module),
                onClose: router.dismiss
            )
            content
        }
        .task { await viewModel.load() }
        // 토스트는 내지 않고(버튼 문구로 알린다) 햅틱만 낸다.
        .copyFeedback(clipboard)
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .loading:
            ProgressView()
                .frame(maxWidth: .infinity, minHeight: Layout.placeholderHeight)
        case let .failed(error):
            VStack(spacing: Layout.failureSpacing) {
                Text(error.message)
                    .appText(\.bodyMedium, color: \.textPrimary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                if viewModel.canRetry {
                    Button(String(localized: "다시 시도", bundle: .module)) {
                        Task { await viewModel.load() }
                    }
                    .buttonStyle(.appPrimary(size: .large))
                }
            }
        case .loaded:
            if let trip = viewModel.trip, let invite = viewModel.invite {
                linkCard(trip: trip, link: invite.inviteLink)
                // 친구 초대 팝업(33_7.6)과 같은 버튼 묶음이다.
                VStack(spacing: theme.metrics.spacing.sm) {
                    TripKakaoButton(
                        title: String(localized: "카카오톡으로 공유하기", bundle: .module),
                        size: .sheet,
                        share: kakaoShare,
                        message: .confirmedSchedule(trip: trip, invite: invite)
                    )
                    TripPopupCopyLinkButton { clipboard.copy(invite.inviteLink, showsToast: false) }
                    TripShareFailureText(share: kakaoShare)
                }
            }
        }
    }

    /// 옅은 보라 카드. 여행 이름, "지역 · 기간 · 장소 n곳", 링크.
    private func linkCard(trip: TripDetailViewState, link: String) -> some View {
        VStack(alignment: .leading, spacing: Layout.cardLineSpacing) {
            Text(trip.title)
                .appText(\.bodyMediumStrong, color: \.textPrimary)
            Text(TripConfirmedSummary.tripText(for: trip))
                .appText(\.caption, color: \.textSecondary)
            Text(link)
                .appText(\.captionStrong, color: \.accentText)
                .lineLimit(1)
                .truncationMode(.middle)
                .padding(.top, Layout.linkTopPadding)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(theme.metrics.spacing.lg)
        .background(
            theme.colors.accentSubtle,
            in: RoundedRectangle(cornerRadius: theme.metrics.radius.md, style: .continuous)
        )
        .accessibilityElement(children: .combine)
    }

    private enum Layout {
        /// 시안 5.8: 머리·카드·버튼 사이 20.
        static let sectionSpacing: CGFloat = 20
        static let cardLineSpacing: CGFloat = 4
        static let linkTopPadding: CGFloat = 8
        static let placeholderHeight: CGFloat = 120
        static let failureSpacing: CGFloat = 12
    }
}
