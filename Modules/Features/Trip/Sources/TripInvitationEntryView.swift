//
//  TripInvitationEntryView.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 초대 링크 진입(시안 86:2089). 초대자·여행 요약을 보이고 "참여하기"로 참여를 요청한다.
///
/// 참여 요청과 이후 이동은 띄운 쪽(`TripInvitationView`)이 한다. 요청 중에는 버튼을 막고 진행을 보인다.
struct TripInvitationEntryView: View {
    let state: TripInvitationViewState
    let isJoining: Bool
    let onJoin: () -> Void
    let onClose: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        AppCompletionLayout(
            eyebrow: String(localized: "\(state.inviterNickname) 님이 초대했어요", bundle: .module),
            title: state.title,
            onClose: onClose,
            illustration: {
                AppIllustrationPlaceholder()
                    .frame(width: Layout.illustrationWidth, height: Layout.illustrationHeight)
            },
            content: { summary },
            actions: {
                Button(action: onJoin) {
                    if isJoining {
                        ProgressView()
                    } else {
                        Text(String(localized: "참여하기", bundle: .module))
                    }
                }
                .buttonStyle(.appPrimary(size: .large))
                .disabled(isJoining)
            }
        )
        .toolbar(.hidden, for: .navigationBar)
    }

    /// 구분선 있는 요약 4행과 안내. `AppCompletionLayout` 이 두 벌 만들 수 있어 상태 없이 값만 그린다.
    private var summary: some View {
        VStack(alignment: .leading, spacing: Layout.noticeTopPadding) {
            VStack(spacing: 0) {
                AppDivider()
                ForEach(rows, id: \.title) { row in
                    AppKeyValueRow(title: row.title, value: row.value)
                        .padding(.vertical, Layout.rowVerticalPadding)
                    AppDivider()
                }
            }
            Text(String(localized: "참여하면 후보에 좋아요·별로를 남기고\n가고 싶은 장소를 제안할 수 있어요", bundle: .module))
                .appText(\.caption, color: \.textSecondary)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var rows: [(title: String, value: String)] {
        [
            (String(localized: "지역", bundle: .module), state.region),
            (String(localized: "기간", bundle: .module), state.dateRangeWithWeekday),
            (String(localized: "후보", bundle: .module), String(localized: "\(state.candidateCount)곳", bundle: .module)),
            (
                String(localized: "참여 인원", bundle: .module),
                String(localized: "\(state.memberCount)/\(state.capacity)명", bundle: .module)
            ),
        ]
    }

    private enum Layout {
        static let illustrationWidth: CGFloat = 120
        static let illustrationHeight: CGFloat = 100
        static let rowVerticalPadding: CGFloat = 12
        static let noticeTopPadding: CGFloat = 16
    }
}
