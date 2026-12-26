//
//  TripInvitePopupContent.swift
//  Trip
//

import DesignSystem
import Domain
import SwiftUI

/// 친구 초대 팝업의 카드 내용(Figma「디자인 최종」33_7.6). 카드와 딤은 띄우는 쪽이 `appPopup` 으로 그린다.
///
/// 제목·닫기, 남은 자리 안내, 여행 카드(이름·지역·기간·멤버), 카카오톡 초대 버튼 순이다.
/// 여행을 읽는 동안에는 같은 크기로 자리만 잡고 버튼에 진행 표시를 둔다. 실패하면 같은 자리에 안내와 다시 시도를 보인다.
struct TripInvitePopupContent: View {
    let state: TripInviteLoadState
    let kakaoShare: TripKakaoShare
    let onRetry: () -> Void
    let onClose: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.metrics.spacing.sm) {
            header
            switch state {
            case .loading:
                details(nil)
            case let .loaded(invite):
                details(invite)
            case let .failed(error):
                details(nil)
                    .hidden()
                    .overlay(alignment: .topLeading) { failure(error) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var header: some View {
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
    }

    /// 안내·여행 카드·초대 버튼. 여행을 읽기 전(`nil`)에도 같은 크기로 자리를 잡는다.
    private func details(_ invite: TripInviteViewState?) -> some View {
        VStack(alignment: .leading, spacing: theme.metrics.spacing.xl) {
            seatMessage(invite)
            tripCard(invite)
            VStack(spacing: theme.metrics.spacing.sm) {
                TripKakaoButton(size: .sheet, share: kakaoShare, message: invite.map { .invitation($0) })
                TripShareFailureText(share: kakaoShare)
            }
        }
    }

    /// 남은 자리에 따라 문구 길이가 다르다. 두 문구를 모두 숨겨 깔아 어느 쪽이든 높이가 같게 한다.
    private func seatMessage(_ invite: TripInviteViewState?) -> some View {
        ZStack(alignment: .topLeading) {
            seatText(remainingSeats: 0).hidden()
            seatText(remainingSeats: 1).hidden()
            if let invite {
                seatText(remainingSeats: invite.remainingSeats)
            }
        }
    }

    private func seatText(remainingSeats: Int) -> some View {
        Text(message(remainingSeats: remainingSeats))
            .appText(\.bodyRelaxed, color: \.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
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

    /// 읽기 전에는 빈 줄로 자리를 잡는다. 글이 길어도 카드 높이가 바뀌지 않게 한 줄로 줄여 보인다.
    private func tripCard(_ invite: TripInviteViewState?) -> some View {
        VStack(alignment: .leading, spacing: theme.metrics.spacing.xs) {
            Text(invite?.title ?? Placeholder.blankLine)
                .appText(\.bodyMediumStrong, color: \.textPrimary)
            Text(invite?.cardSummary ?? Placeholder.blankLine)
                .appText(\.caption, color: \.textSecondary)
        }
        .lineLimit(1)
        .minimumScaleFactor(Layout.minimumTextScale)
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
        static let minimumTextScale: CGFloat = 0.7
        /// `AppIconButton` 의 누르는 영역(44)과 아이콘(24) 차이의 절반.
        static let closeButtonInset: CGFloat = 10
    }

    private enum Placeholder {
        /// 글 한 줄 높이만 차지한다. 빈 문자열은 높이가 없다.
        static let blankLine = " "
    }
}
