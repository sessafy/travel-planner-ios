//
//  TripInviteView.swift
//  Trip
//

import DesignSystem
import Domain
import Navigation
import SwiftUI

/// 동행자 초대. 여는 곳에 따라 두 모양이다.
///
/// - 여행을 막 만들었으면(`isNewlyCreated`) 만들기 흐름의 2/2 단계 전체 화면이다(Figma「디자인 최종」08_2.4).
///   닫거나 "나중에 하기"를 누르면 탭 루트로 돌아간다.
/// - 상세·확정 불가 안내에서 열면 가운데 팝업 "친구를 초대해요"다(33_7.6, `PresentationStyle.popup`).
///   카드와 딤은 띄우는 쪽(RootView)이 그리고, 이 뷰는 카드 내용만 그린다. 닫으면 팝업만 닫힌다.
///
/// 서버 명세대로 초대 코드는 보이지 않고 링크만 보인다. 링크 복사는 `TripClipboard` 로 실제 클립보드에 쓴다.
/// 카카오톡 초대는 App 이 주입한 `sharer` 로 보낸다. 초대 링크·인원은 `viewModel` 이 서버의 여행 상세에서 만든다(결정 I9).
public struct TripInviteView: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다. 다시 그려지며 새로 받은 값은 버린다.
    /// - Parameter sharer: 카카오톡 공유. App 이 카카오 SDK 어댑터를 넘긴다.
    public init(
        viewModel: TripInviteViewModel,
        isNewlyCreated: Bool,
        router: any Routing,
        sharer: any TripKakaoSharing
    ) {
        self.init(
            viewModel: viewModel,
            isNewlyCreated: isNewlyCreated,
            router: router,
            sharer: sharer,
            pasteboard: SystemPasteboard()
        )
    }

    init(
        viewModel: TripInviteViewModel,
        isNewlyCreated: Bool,
        router: any Routing,
        sharer: any TripKakaoSharing,
        pasteboard: any TripPasteboard
    ) {
        _viewModel = State(initialValue: viewModel)
        self.isNewlyCreated = isNewlyCreated
        self.router = router
        _clipboard = State(initialValue: TripClipboard(pasteboard: pasteboard))
        _kakaoShare = State(initialValue: TripKakaoShare(sharer: sharer))
    }

    @State private var viewModel: TripInviteViewModel
    private let isNewlyCreated: Bool
    private let router: any Routing

    @State private var clipboard: TripClipboard
    @State private var kakaoShare: TripKakaoShare
    @Environment(\.theme) private var theme

    public var body: some View {
        Group {
            if isNewlyCreated {
                screen
                    .toolbar(.hidden, for: .navigationBar)
                    .navigationBarBackButtonHidden()
                    .kakaoShareFailureToast(kakaoShare, clipboard: clipboard)
            } else {
                TripInvitePopupContent(
                    state: viewModel.state,
                    kakaoShare: kakaoShare,
                    onCopyLink: { clipboard.copy($0, showsToast: false) },
                    onRetry: { Task { await viewModel.load() } },
                    onClose: router.dismiss
                )
            }
        }
        .copyFeedback(clipboard)
        .task { await viewModel.load() }
    }

    // MARK: 만든 직후 전체 화면(08_2.4)

    @ViewBuilder
    private var screen: some View {
        switch viewModel.state {
        case .loading:
            TripModalLoadingView(onClose: close)
        case let .loaded(state):
            loadedScreen(state)
        case let .failed(error):
            failureScreen(error)
        }
    }

    private func loadedScreen(_ state: TripInviteViewState) -> some View {
        AppCompletionLayout(
            title: String(localized: "여행을 만들었어요", bundle: .module),
            subtitle: state.tripSummary,
            onClose: close,
            illustration: {
                AppIllustrationImage(.flag)
                    .frame(width: Layout.illustrationWidth, height: Layout.illustrationHeight)
            },
            content: { inviteCard(state) },
            actions: {
                TripKakaoButton(share: kakaoShare, message: .invitation(state))
                Button(String(localized: "나중에 하기", bundle: .module), action: close)
                    .buttonStyle(.appTextButton)
            }
        )
    }

    /// 읽기 실패. 없는 여행이 아니면 다시 시도할 수 있다. 내비게이션 바를 숨겨 닫기를 함께 둔다.
    private func failureScreen(_ error: TripError) -> some View {
        VStack(spacing: Layout.failureSpacing) {
            Text(error.message)
                .appText(\.bodyMedium, color: \.textPrimary)
                .multilineTextAlignment(.center)
            if error != .notFound {
                Button(String(localized: "다시 시도", bundle: .module)) {
                    Task { await viewModel.load() }
                }
                .buttonStyle(.appPrimary(size: .large))
            }
            Button(String(localized: "닫기", bundle: .module), action: close)
                .buttonStyle(.appSecondary(size: .large))
        }
        .padding(.horizontal, Layout.failureHorizontalPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// "동행자 초대 · 1/4명 · 3자리 남음", 초대 링크와 복사 버튼, 안내.
    private func inviteCard(_ state: TripInviteViewState) -> some View {
        VStack(alignment: .leading, spacing: theme.metrics.spacing.md) {
            HStack(alignment: .firstTextBaseline) {
                Text(String(localized: "동행자 초대", bundle: .module))
                    .appText(\.bodyMediumStrong, color: \.textPrimary)
                Spacer(minLength: theme.metrics.spacing.sm)
                Text(state.memberSummary)
                    .appText(\.caption, color: \.textSecondary)
            }

            VStack(alignment: .leading, spacing: theme.metrics.spacing.xs) {
                Text(String(localized: "초대 링크", bundle: .module))
                    .appText(\.caption, color: \.textSecondary)
                HStack(spacing: theme.metrics.spacing.sm) {
                    Text(state.inviteLink)
                        .appText(\.bodyMediumStrong, color: \.accentText)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button(String(localized: "링크 복사", bundle: .module)) { clipboard.copy(state.inviteLink) }
                        .buttonStyle(.appCapsule)
                }
                .padding(.horizontal, theme.metrics.spacing.md)
                .padding(.vertical, theme.metrics.spacing.sm)
                .background(
                    theme.colors.accentSubtle,
                    in: RoundedRectangle(cornerRadius: theme.metrics.radius.sm, style: .continuous)
                )
            }

            Text(String(
                localized: "받은 사람은 링크를 눌러 바로 참여할 수 있어요. 확정 후에도 자리가 남아 있으면 참여할 수 있어요.",
                bundle: .module
            ))
            .appText(\.caption, color: \.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(theme.metrics.spacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            theme.colors.surface,
            in: RoundedRectangle(cornerRadius: theme.metrics.radius.md, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: theme.metrics.radius.md, style: .continuous)
                .strokeBorder(theme.colors.border, lineWidth: theme.metrics.border.regular)
        }
        .multilineTextAlignment(.leading)
    }

    private func close() {
        router.popToRoot()
    }

    private enum Layout {
        static let illustrationWidth: CGFloat = 120
        static let illustrationHeight: CGFloat = 97
        static let failureSpacing: CGFloat = 16
        static let failureHorizontalPadding: CGFloat = 20
    }
}

#Preview("만든 직후") {
    NavigationStack {
        TripInviteView(
            viewModel: TripInviteViewModel(
                id: TripDetailViewState.soloSampleID,
                tripRepository: PreviewTripRepository(),
                inviteLinkScheme: "travelplanner"
            ),
            isNewlyCreated: true,
            router: Router(),
            sharer: UnavailableTripKakaoSharer()
        )
    }
    .theme(.standard)
}

#Preview("친구 초대 팝업") {
    Color.clear
        .appPopup(isPresented: .constant(true)) {
            TripInviteView(
                viewModel: TripInviteViewModel(
                    id: TripDetailViewState.sample.id,
                    tripRepository: PreviewTripRepository(),
                    inviteLinkScheme: "travelplanner"
                ),
                isNewlyCreated: false,
                router: Router(),
                sharer: UnavailableTripKakaoSharer()
            )
        }
        .theme(.standard)
}
