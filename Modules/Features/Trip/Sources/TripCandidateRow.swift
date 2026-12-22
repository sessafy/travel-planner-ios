//
//  TripCandidateRow.swift
//  Trip
//

import DesignSystem
import SwiftUI

/// 후보 장소 한 줄. 장소명·날짜·"…", 주소·제안자, 메모, 반응 칩(디자인 최종 3.1).
///
/// "…"는 계획자가 확정 전에만 보인다(`onMore`). 누르면 상세가 수정·삭제 팝업(3.4)을 띄운다.
///
/// 칩은 선택과 수를 먼저 바꿔 보인다(`TripCandidate.count(of:showing:)`). 저장은 바인딩을 넘긴 쪽(`TripCandidateList`)이 맡는다.
/// 탭을 오가도 선택이 남도록 반응은 `TripDetailView` 가 들고 바인딩으로 넘긴다.
struct TripCandidateRow: View {
    let candidate: TripCandidate
    @Binding var myReaction: TripReaction?
    /// 확정된 여행이면 `false`. 반응 칩을 누를 수 없다.
    var isEditable = true
    /// "…"를 눌렀을 때. `nil` 이면 버튼을 그리지 않는다.
    var onMore: (() -> Void)?

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(candidate.name)
                    .appText(\.label, color: \.textPrimary)
                Spacer(minLength: theme.metrics.spacing.sm)
                if let dayText = TripCandidateDayText.text(for: candidate.scheduledDays) {
                    Text(dayText)
                        .appText(\.micro, color: \.accentText)
                }
                if let onMore {
                    Button(action: onMore) {
                        Image(.more)
                            .appIcon(\.sm)
                            .foregroundStyle(theme.colors.textTertiary)
                            .frame(width: Layout.moreSize, height: Layout.moreSize)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    // 버튼 영역은 넉넉하지만 줄 높이를 늘리지 않게 위아래를 겹친다.
                    .padding(.vertical, -Layout.moreOverhang)
                    .accessibilityLabel(String(localized: "\(candidate.name) 더보기", bundle: .module))
                }
            }
            Text(candidate.addressAndProposer)
                .appText(\.caption, color: \.textSecondary)
                .padding(.top, Layout.addressSpacing)

            if let memo = candidate.memo {
                Text(memo)
                    .appText(\.bodySmall, color: \.textBody)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, Layout.memoHorizontalPadding)
                    .padding(.vertical, Layout.memoVerticalPadding)
                    .background(
                        theme.colors.surfaceMuted,
                        in: RoundedRectangle(cornerRadius: Layout.memoCornerRadius, style: .continuous)
                    )
                    .padding(.top, Layout.memoSpacing)
            }

            HStack(spacing: theme.metrics.spacing.sm) {
                AppChip(
                    text: String(localized: "좋아요 \(candidate.count(of: .like, showing: myReaction))", bundle: .module),
                    isSelected: myReaction == .like
                ) { toggle(.like) }
                AppChip(
                    text: String(localized: "별로 \(candidate.count(of: .dislike, showing: myReaction))", bundle: .module),
                    isSelected: myReaction == .dislike
                ) { toggle(.dislike) }
            }
            .disabled(!isEditable)
            .padding(.top, Layout.chipSpacing)
        }
        .padding(.top, Layout.topPadding)
        .padding(.bottom, Layout.bottomPadding)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(theme.colors.separator)
                .frame(height: theme.metrics.border.regular)
        }
    }

    private func toggle(_ reaction: TripReaction) {
        myReaction = myReaction == reaction ? nil : reaction
    }

    private enum Layout {
        static let topPadding: CGFloat = 14
        static let bottomPadding: CGFloat = 15
        static let addressSpacing: CGFloat = 2
        static let memoSpacing: CGFloat = 8
        static let memoHorizontalPadding: CGFloat = 10
        static let memoVerticalPadding: CGFloat = 8
        static let memoCornerRadius: CGFloat = 10
        static let chipSpacing: CGFloat = 10
        static let moreSize: CGFloat = 32
        static let moreOverhang: CGFloat = 8
    }
}
