//
//  TripInviteView.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI

/// 동행자 초대 화면(시안 86:1531, 여행 만들기 2/2 단계).
///
/// 여행을 막 만들었으면(`isNewlyCreated`) 만들기 흐름의 다음 단계로 push 되고, 닫으면 탭 루트로 돌아간다.
/// 상세에서 열면 전체 화면 모달이고, 닫으면 모달만 닫힌다(계획 D8).
/// 카카오톡 초대는 SDK 가 없어 동작하지 않는다. 코드·링크 복사는 `TripClipboard` 로 실제 클립보드에 쓴다.
public struct TripInviteView: View {
    public init(state: TripInviteViewState, isNewlyCreated: Bool, router: any Routing) {
        self.init(state: state, isNewlyCreated: isNewlyCreated, router: router, pasteboard: SystemPasteboard())
    }

    init(state: TripInviteViewState, isNewlyCreated: Bool, router: any Routing, pasteboard: any TripPasteboard) {
        self.state = state
        self.isNewlyCreated = isNewlyCreated
        self.router = router
        _clipboard = State(initialValue: TripClipboard(pasteboard: pasteboard))
    }

    private let state: TripInviteViewState
    private let isNewlyCreated: Bool
    private let router: any Routing

    @State private var clipboard: TripClipboard
    @Environment(\.theme) private var theme

    public var body: some View {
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
            content: { inviteCard },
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
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden()
        .copyFeedback(clipboard)
    }

    private var inviteCard: some View {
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
    }
}
