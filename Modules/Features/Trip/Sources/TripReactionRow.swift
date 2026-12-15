//
//  TripReactionRow.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 반응 현황의 후보 한 줄(디자인 최종 4.1). 이름·DAY, 주소, 멤버별 반응 아바타, 오른쪽에 좋아요·별로 수.
///
/// 아바타는 멤버 순서(계획자가 맨 앞)대로 그리고 반응을 테두리로 보인다(`TripMemberAvatar`).
/// 수치는 글자로도 보여 주므로 테두리 색은 장식이다.
struct TripReactionRow: View {
    let candidate: TripCandidate
    let members: [TripMember]

    @Environment(\.theme) private var theme

    var body: some View {
        HStack(alignment: .top, spacing: theme.metrics.spacing.md) {
            VStack(alignment: .leading, spacing: theme.metrics.spacing.xs) {
                HStack(alignment: .firstTextBaseline, spacing: theme.metrics.spacing.sm) {
                    Text(candidate.name)
                        .appText(\.label, color: \.textPrimary)
                    if let dayText = TripCandidateDayText.text(for: candidate.scheduledDays) {
                        Text(dayText)
                            .appText(\.micro, color: \.accentText)
                    }
                }
                if let address = candidate.address {
                    Text(address)
                        .appText(\.caption, color: \.textSecondary)
                }
                avatars
                    .padding(.top, theme.metrics.spacing.xs)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .trailing, spacing: Layout.countSpacing) {
                Text(String(localized: "좋아요 \(candidate.likeCount)", bundle: .module))
                    .appText(\.captionStrong, color: \.accentText)
                Text(String(localized: "별로 \(candidate.dislikeCount)", bundle: .module))
                    .appText(\.caption, color: \.textSecondary)
            }
        }
        .padding(.vertical, Layout.verticalPadding)
        .accessibilityElement(children: .combine)
    }

    private var avatars: some View {
        HStack(spacing: Layout.avatarSpacing) {
            ForEach(members) { member in
                TripMemberAvatar(color: member.avatarColor, ring: ring(for: member), diameter: Layout.avatarDiameter)
            }
        }
    }

    private func ring(for member: TripMember) -> TripMemberAvatar.Ring {
        candidate.memberReactions[member.id].map(TripMemberAvatar.Ring.reaction) ?? .pending
    }

    private enum Layout {
        static let verticalPadding: CGFloat = 14
        static let avatarDiameter: CGFloat = 18
        static let avatarSpacing: CGFloat = 4
        static let countSpacing: CGFloat = 4
    }
}
