//
//  TripCandidatePickerSheet.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI

/// 일정에 넣을 후보를 고르는 시트(시안 86:1827). 반응 좋은 순으로 늘어놓고 여러 곳을 고른다.
///
/// 그날 일정에 이미 있는 후보는 고를 수 없다. 서버 연동 전이라 "n곳 추가"는 시트를 닫기만 한다.
public struct TripCandidatePickerSheet: View {
    public init(state: TripDetailViewState, dayID: TripScheduleDay.ID, router: any Routing) {
        day = state.scheduleDays.first { $0.id == dayID }
        candidates = TripCandidatePickerOrdering.sorted(state.candidates)
        self.router = router
    }

    private let day: TripScheduleDay?
    private let candidates: [TripCandidate]
    private let router: any Routing

    @State private var selectedIDs: Set<TripCandidate.ID> = []
    @Environment(\.theme) private var theme

    public var body: some View {
        AppFittedSheet {
            VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
                VStack(alignment: .leading, spacing: theme.metrics.spacing.sm) {
                    Text(String(localized: "\(day?.title ?? "") 일정", bundle: .module))
                        .appText(\.titleSmall, color: \.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(String(localized: "반응 좋은 순이에요.", bundle: .module))
                        .appText(\.bodyMedium, color: \.textSecondary)
                }

                VStack(spacing: 0) {
                    ForEach(candidates) { candidate in
                        row(for: candidate)
                    }
                }

                Button(String(localized: "\(selectedIDs.count)곳 추가", bundle: .module)) {
                    router.dismiss()
                }
                .buttonStyle(.appPrimary(size: .large))
                .disabled(selectedIDs.isEmpty)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private func row(for candidate: TripCandidate) -> some View {
        let isScheduled = isScheduled(candidate)
        return Toggle(isOn: binding(for: candidate)) {
            VStack(alignment: .leading, spacing: Layout.rowTextSpacing) {
                Text(candidate.name)
                    .appText(\.bodyLarge, color: isScheduled ? \.textDisabled : \.textPrimary)
                Text(detail(for: candidate, isScheduled: isScheduled))
                    .appText(\.caption, color: isScheduled ? \.textDisabled : \.textSecondary)
            }
        }
        .toggleStyle(.appCheckbox(alignment: .trailing))
        .disabled(isScheduled)
        .padding(.vertical, Layout.rowVerticalPadding)
    }

    private func binding(for candidate: TripCandidate) -> Binding<Bool> {
        Binding {
            selectedIDs.contains(candidate.id)
        } set: { isOn in
            if isOn {
                selectedIDs.insert(candidate.id)
            } else {
                selectedIDs.remove(candidate.id)
            }
        }
    }

    private func isScheduled(_ candidate: TripCandidate) -> Bool {
        TripCandidatePickerRule.isScheduled(candidate, in: day)
    }

    /// "주소 · 좋아요 n". 별로가 더 많으면 "주소 · 별로 n". 주소가 없으면 반응 수만.
    private func detail(for candidate: TripCandidate, isScheduled: Bool) -> String {
        if isScheduled {
            return String(localized: "이 날 일정에 있어요", bundle: .module)
        }
        let shown = TripCandidatePickerRule.shownReaction(for: candidate)
        let reaction = switch shown.reaction {
        case .like:
            String(localized: "좋아요 \(shown.count)", bundle: .module)
        case .dislike:
            String(localized: "별로 \(shown.count)", bundle: .module)
        }
        guard let address = candidate.address else { return reaction }
        return String(localized: "\(address) · \(reaction)", bundle: .module)
    }

    private enum Layout {
        static let sectionSpacing: CGFloat = 24
        static let rowTextSpacing: CGFloat = 2
        static let rowVerticalPadding: CGFloat = 6
    }
}
