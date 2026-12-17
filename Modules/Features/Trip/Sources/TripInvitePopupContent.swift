//
//  TripInvitePopupContent.swift
//  Trip
//

import DesignSystem
import Domain
import SwiftUI

/// 친구 초대 팝업의 카드 내용(Figma「디자인 최종」33_7.6). 카드와 딤은 띄우는 쪽이 `appPopup` 으로 그린다.
///
/// 제목·닫기, 남은 자리 안내, 여행 카드(이름·지역·기간·멤버·링크), 카카오톡 초대·링크 복사 버튼 순이다.
/// 여행을 읽는 동안에는 같은 제목 아래 진행 표시를, 실패하면 안내와 다시 시도를 보인다.
struct TripInvitePopupContent: View {
    let state: TripInviteLoadState
    let kakaoShare: TripKakaoShare
    let onCopyLink: (String) -> Void
    let onRetry: () -> Void
    let onClose: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.metrics.spacing.xl) {
            header
            switch state {
            case .loading:
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: Layout.loadingHeight)
            case let .loaded(invite):
                tripCard(invite)
                VStack(spacing: theme.metrics.spacing.sm) {
                    TripKakaoButton(size: .sheet, share: kakaoShare, message: .invitation(invite))
                    TripPopupCopyLinkButton { onCopyLink(invite.inviteLink) }
                    TripShareFailureText(share: kakaoShare)
                }
            case let .failed(error):
                failure(error)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: theme.metrics.spacing.sm) {
            HStack(alignment: .center) {
                Text(String(localized: "친구를 초대해요", bundle: .module))
                    .appText(\.titleMedium, color: \.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: theme.metrics.spacing.sm)
                AppIconButton(
                    icon: .close,
                    accessibilityLabel: String(localized: "닫기", bundle: .module),
                    action: onClose
                )
                // 아이콘은 제목 줄에 맞추고, 누르는 영역(44)은 카드 여백 쪽으로 넘친다.
                .padding(-Layout.closeButtonInset)
            }
            if case let .loaded(invite) = state {
                Text(message(remainingSeats: invite.remainingSeats))
                    .appText(\.bodyRelaxed, color: \.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// "1자리 남았어요. 받은 사람은 링크를 눌러 바로 참여할 수 있어요." 자리가 없으면 다 찼다고만 알린다.
    private func message(remainingSeats: Int) -> String {
        guard remainingSeats > 0 else {
            return String(localized: "참여 인원이 다 찼어요. 자리가 생기면 같은 링크로 참여할 수 있어요.", bundle: .module)
        }
        return String(
            localized: "\(remainingSeats)자리 남았어요. 받은 사람은 링크를 눌러 바로 참여할 수 있어요.",
            bundle: .module
        )
    }

    private func tripCard(_ invite: TripInviteViewState) -> some View {
        VStack(alignment: .leading, spacing: theme.metrics.spacing.xs) {
            Text(invite.title)
                .appText(\.bodyMediumStrong, color: \.textPrimary)
            Text(invite.cardSummary)
                .appText(\.caption, color: \.textSecondary)
            Text(invite.inviteLink)
                .appText(\.bodyMediumStrong, color: \.accentText)
                .lineLimit(1)
                .truncationMode(.middle)
                .padding(.top, theme.metrics.spacing.xs)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(theme.metrics.spacing.lg)
        .background(
            theme.colors.accentSubtle,
            in: RoundedRectangle(cornerRadius: theme.metrics.radius.md, style: .continuous)
        )
        .accessibilityElement(children: .combine)
    }

    private func failure(_ error: TripError) -> some View {
        VStack(alignment: .leading, spacing: theme.metrics.spacing.lg) {
            Text(error.message)
                .appText(\.bodyRelaxed, color: \.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if error != .notFound {
                Button(String(localized: "다시 시도", bundle: .module), action: onRetry)
                    .buttonStyle(.appPrimary(size: .sheet))
            }
        }
    }

    private enum Layout {
        static let loadingHeight: CGFloat = 120
        /// `AppIconButton` 의 누르는 영역(44)과 아이콘(24) 차이의 절반.
        static let closeButtonInset: CGFloat = 10
    }
}
