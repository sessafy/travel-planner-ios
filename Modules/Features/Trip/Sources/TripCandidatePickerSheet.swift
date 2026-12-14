//
//  TripCandidatePickerSheet.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI

/// 일정에 넣을 후보를 고르는 시트(시안 86:1827). 반응 좋은 순으로 늘어놓고 여러 곳을 고른다.
///
/// 후보와 일정은 `TripCandidatePickerViewModel` 이 읽는다. 그날 일정에 이미 있는 후보는 고를 수 없다.
/// "n곳 추가"는 일정에 넣은 뒤 시트를 닫는다(`onAdded`). 실패하면 시트 안에 알림을 띄운다. 넣는 중에는 닫지 못한다.
public struct TripCandidatePickerSheet: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다.
    public init(viewModel: TripCandidatePickerViewModel, router: any Routing) {
        _viewModel = State(initialValue: viewModel)
        self.router = router
    }

    @State private var viewModel: TripCandidatePickerViewModel
    private let router: any Routing

    @Environment(\.theme) private var theme

    public var body: some View {
        AppFittedSheet {
            VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
                VStack(alignment: .leading, spacing: theme.metrics.spacing.sm) {
                    Text(heading)
                        .appText(\.titleSmall, color: \.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(String(localized: "반응 좋은 순이에요.", bundle: .module))
                        .appText(\.bodyMedium, color: \.textSecondary)
                }
                content
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        // 늦게 온 성공(`onAdded` = `router.dismiss()`)이 그때 떠 있는 다른 시트를 닫지 않게 한다(결정 K7 과 같다).
        .interactiveDismissDisabled(viewModel.isAdding)
        .task { await viewModel.load() }
        .alert(
            String(localized: "요청을 처리하지 못했어요", bundle: .module),
            isPresented: isShowingFailure,
            presenting: viewModel.failure
        ) { _ in
            Button(String(localized: "확인", bundle: .module), role: .cancel) {}
        } message: { failure in
            Text(failure.message)
        }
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
                Button(String(localized: "다시 시도", bundle: .module)) {
                    Task { await viewModel.load() }
                }
                .buttonStyle(.appPrimary(size: .large))
                Button(String(localized: "닫기", bundle: .module)) { router.dismiss() }
                    .buttonStyle(.appMuted(size: .large))
            }
        case .loaded:
            if viewModel.candidates.isEmpty {
                // 시안에 없는 빈 상태다. 디자인 확인 전 임시 문구(R1-4).
                Text(String(localized: "후보 탭에서 먼저 장소를 추가해 주세요.", bundle: .module))
                    .appText(\.bodyMedium, color: \.textSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: Layout.placeholderHeight)
            } else {
                VStack(spacing: 0) {
                    ForEach(viewModel.candidates) { candidate in
                        row(for: candidate)
                    }
                }
            }

            Button(String(localized: "\(viewModel.selectedIDs.count)곳 추가", bundle: .module)) {
                Task { await viewModel.add() }
            }
            .buttonStyle(.appPrimary(size: .large))
            .disabled(viewModel.selectedIDs.isEmpty || viewModel.isAdding)
        }
    }

    /// "첫째 날 12.27 일정". 날짜는 일정을 읽은 뒤에 붙는다.
    private var heading: String {
        guard let dateText = viewModel.dateText else {
            return String(localized: "\(viewModel.title) 일정", bundle: .module)
        }
        return String(localized: "\(viewModel.title) \(dateText) 일정", bundle: .module)
    }

    private var isShowingFailure: Binding<Bool> {
        Binding {
            viewModel.failure != nil
        } set: { isShowing in
            if !isShowing {
                viewModel.failure = nil
            }
        }
    }

    private func row(for candidate: TripCandidate) -> some View {
        let isScheduled = !viewModel.isSelectable(candidate)
        return Toggle(isOn: binding(for: candidate)) {
            VStack(alignment: .leading, spacing: Layout.rowTextSpacing) {
                Text(candidate.name)
                    .appText(\.bodyLarge, color: isScheduled ? \.textDisabled : \.textPrimary)
                Text(detail(for: candidate, isScheduled: isScheduled))
                    .appText(\.caption, color: isScheduled ? \.textDisabled : \.textSecondary)
            }
        }
        .toggleStyle(.appCheckbox(alignment: .trailing))
        .disabled(isScheduled || viewModel.isAdding)
        .padding(.vertical, Layout.rowVerticalPadding)
    }

    private func binding(for candidate: TripCandidate) -> Binding<Bool> {
        Binding {
            viewModel.selectedIDs.contains(candidate.id)
        } set: { isOn in
            viewModel.setSelected(isOn, candidateID: candidate.id)
        }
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
        static let placeholderHeight: CGFloat = 120
        static let failureSpacing: CGFloat = 12
    }
}
