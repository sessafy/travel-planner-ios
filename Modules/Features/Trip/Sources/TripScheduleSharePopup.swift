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
/// 받은 사람은 같은 초대 링크로 참여해 확정된 일정을 본다. 메시지에 실을 여행과 링크는 확정 완료 화면과 같은
/// `TripConfirmedViewModel` 이 만든다. 카카오톡 공유는 App 이 주입한 `sharer` 로 보낸다. 링크 복사는 아직 두지 않는다.
public struct TripScheduleSharePopup: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다.
    /// - Parameter sharer: 카카오톡 공유. App 이 카카오 SDK 어댑터를 넘긴다.
    public init(viewModel: TripConfirmedViewModel, router: any Routing, sharer: any TripKakaoSharing) {
        _viewModel = State(initialValue: viewModel)
        self.router = router
        _kakaoShare = State(initialValue: TripKakaoShare(sharer: sharer))
    }

    @State private var viewModel: TripConfirmedViewModel
    private let router: any Routing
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
                VStack(spacing: theme.metrics.spacing.sm) {
                    TripKakaoButton(
                        title: String(localized: "카카오톡으로 공유하기", bundle: .module),
                        size: .sheet,
                        share: kakaoShare,
                        message: .confirmedSchedule(trip: trip, invite: invite)
                    )
                    TripShareFailureText(share: kakaoShare)
                }
            }
        }
    }

    private enum Layout {
        /// 시안 5.8: 머리·버튼 사이 20.
        static let sectionSpacing: CGFloat = 20
        static let placeholderHeight: CGFloat = 120
        static let failureSpacing: CGFloat = 12
    }
}
