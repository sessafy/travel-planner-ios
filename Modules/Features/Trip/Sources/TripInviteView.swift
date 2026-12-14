//
//  TripInviteView.swift
//  Trip
//

import DesignSystem
import Domain
import Navigation
import SwiftUI

/// 동행자 초대 화면(시안 86:1531, 여행 만들기 2/2 단계).
///
/// 여행을 막 만들었으면(`isNewlyCreated`) 만들기 흐름의 다음 단계로 push 되고, 닫으면 탭 루트로 돌아간다.
/// 상세에서 열면 전체 화면 모달이고, 닫으면 모달만 닫힌다(계획 D8).
/// 카카오톡 초대는 SDK 가 없어 동작하지 않는다. 코드·링크 복사는 `TripClipboard` 로 실제 클립보드에 쓴다.
/// 초대 코드·링크·인원은 `viewModel` 이 서버의 여행 상세에서 만든다(결정 I9).
public struct TripInviteView: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다. 다시 그려지며 새로 받은 값은 버린다.
    public init(viewModel: TripInviteViewModel, isNewlyCreated: Bool, router: any Routing) {
        self.init(viewModel: viewModel, isNewlyCreated: isNewlyCreated, router: router, pasteboard: SystemPasteboard())
    }

    init(viewModel: TripInviteViewModel, isNewlyCreated: Bool, router: any Routing, pasteboard: any TripPasteboard) {
        _viewModel = State(initialValue: viewModel)
        self.isNewlyCreated = isNewlyCreated
        self.router = router
        _clipboard = State(initialValue: TripClipboard(pasteboard: pasteboard))
    }

    @State private var viewModel: TripInviteViewModel
    private let isNewlyCreated: Bool
    private let router: any Routing

    @State private var clipboard: TripClipboard
    @Environment(\.theme) private var theme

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
        case let .loaded(state):
            loadedBody(state)
        case let .failed(error):
            failureBody(error)
        }
    }

    private func loadedBody(_ state: TripInviteViewState) -> some View {
        AppCompletionLayout(
            title: isNewlyCreated
                ? String(localized: "여행을 만들었어요", bundle: .module)
                : String(localized: "동행자 초대", bundle: .module),
            subtitle: state.tripSummary,
            onClose: close,
            illustration: {
                AppIllustrationPlaceholder()
                    .frame(width: Layout.illustrationWidth, height: Layout.illustrationHeight)
            },
            content: { inviteCard(state) },
            actions: {
                // 카카오톡 공유는 SDK 연동 때 붙인다.
                Button {} label: {
                    Label {
                        Text(String(localized: "카카오톡으로 초대하기", bundle: .module))
                    } icon: {
                        Image(AppBrandImage.kakaoSymbol)
                    }
                }
                .buttonStyle(.appPrimary(size: .large))
                Button(String(localized: "링크 복사", bundle: .module)) { clipboard.copy(state.inviteLink) }
                    .buttonStyle(.appSecondary(size: .large))
                if isNewlyCreated {
                    Button(String(localized: "나중에 하기", bundle: .module), action: close)
                        .buttonStyle(.appTextButton)
                }
            }
        )
        .copyFeedback(clipboard)
    }

    /// 읽기 실패. 없는 여행이 아니면 다시 시도할 수 있다. 내비게이션 바를 숨겨 닫기를 함께 둔다.
    private func failureBody(_ error: TripError) -> some View {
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
                Text(String(localized: "초대코드", bundle: .module))
                    .appText(\.caption, color: \.textSecondary)
                HStack {
                    // `appText` 가 토큰 자간을 환경으로 거므로 `Text` 에 직접 걸어야 넓은 자간이 남는다.
                    Text(state.inviteCode)
                        .tracking(Layout.codeTracking)
                        .appText(\.titleMedium, color: \.accentText)
                        .accessibilityLabel(spelledOut(state.inviteCode))
                    Spacer(minLength: theme.metrics.spacing.sm)
                    Button(String(localized: "복사", bundle: .module)) { clipboard.copy(state.inviteCode) }
                        .buttonStyle(.appCapsule)
                }
                .padding(.horizontal, theme.metrics.spacing.md)
                .padding(.vertical, theme.metrics.spacing.sm)
                .background(
                    theme.colors.accentSubtle,
                    in: RoundedRectangle(cornerRadius: theme.metrics.radius.sm, style: .continuous)
                )
            }

            Text(String(localized: "링크와 코드는 같아요. 확정 후에도 자리가 남아 있으면 참여할 수 있어요", bundle: .module))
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
        if isNewlyCreated {
            router.popToRoot()
        } else {
            router.dismiss()
        }
    }

    /// VoiceOver 가 코드를 한 단어로 읽지 않도록 글자 사이를 띄운다.
    private func spelledOut(_ code: String) -> String {
        code.map(String.init).joined(separator: " ")
    }

    private enum Layout {
        static let illustrationWidth: CGFloat = 120
        static let illustrationHeight: CGFloat = 97
        /// 시안의 넓은 자간.
        static let codeTracking: CGFloat = 6
        static let failureSpacing: CGFloat = 16
        static let failureHorizontalPadding: CGFloat = 20
    }
}
