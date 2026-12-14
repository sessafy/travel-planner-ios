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
/// `TripConfirmedViewModel` 이 만든다. 카카오톡 공유는 SDK 가 없어 동작하지 않는다.
public struct TripScheduleSharePopup: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다.
    public init(viewModel: TripConfirmedViewModel, router: any Routing) {
        self.init(viewModel: viewModel, router: router, pasteboard: SystemPasteboard())
    }

    init(viewModel: TripConfirmedViewModel, router: any Routing, pasteboard: any TripPasteboard) {
        _viewModel = State(initialValue: viewModel)
        self.router = router
        _clipboard = State(initialValue: TripClipboard(pasteboard: pasteboard))
    }

    @State private var viewModel: TripConfirmedViewModel
    private let router: any Routing
    @State private var clipboard: TripClipboard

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
                VStack(spacing: theme.metrics.spacing.sm) {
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
