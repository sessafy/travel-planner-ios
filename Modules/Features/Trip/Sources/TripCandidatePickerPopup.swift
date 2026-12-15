//
//  TripCandidatePickerPopup.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI

/// 일정에 넣을 후보를 고르는 팝업(디자인 최종 5.3). 반응 좋은 순으로 늘어놓고 여러 곳을 고른다.
///
/// 후보와 일정은 `TripCandidatePickerViewModel` 이 읽는다. 그날 일정에 이미 있는 후보는 고를 수 없고
/// 오른쪽에 "이 날 일정에 넣었어요"를 붙인다. "n곳 추가"는 일정에 넣은 뒤 팝업을 닫는다(`onAdded`).
/// 실패하면 알림을 띄운다. 넣는 중에는 닫기와 버튼을 막는다.
public struct TripCandidatePickerPopup: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다.
    public init(viewModel: TripCandidatePickerViewModel, router: any Routing) {
        _viewModel = State(initialValue: viewModel)
        self.router = router
    }

    @State private var viewModel: TripCandidatePickerViewModel
    private let router: any Routing

    @Environment(\.theme) private var theme

    public var body: some View {
        VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
            TripPopupHeader(
                title: String(localized: "\(viewModel.title) 일정", bundle: .module),
                message: String(localized: "반응 좋은 순이에요.", bundle: .module),
                onClose: router.dismiss
            )
            .disabled(viewModel.isAdding)
            content
        }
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
        // 일정 추가 요청 중에 닫히면 결과(다음 화면, 실패 안내)를 보일 곳이 사라진다.
        .popupDismissDisabled(viewModel.isAdding)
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
        return HStack(spacing: theme.metrics.spacing.sm) {
            Toggle(isOn: binding(for: candidate)) {
                VStack(alignment: .leading, spacing: Layout.rowTextSpacing) {
                    Text(candidate.name)
                        .appText(\.label, color: \.textPrimary)
                    Text(detail(for: candidate))
                        .appText(\.caption, color: \.textSecondary)
                }
            }
            .toggleStyle(.appCheckbox(alignment: .leading))
            .disabled(isScheduled || viewModel.isAdding)
            if isScheduled {
                Text(String(localized: "이 날 일정에 넣었어요", bundle: .module))
                    .appText(\.caption, color: \.accentText)
                    .fixedSize()
            }
        }
        .padding(.vertical, Layout.rowVerticalPadding)
        .accessibilityElement(children: .combine)
    }

    private func binding(for candidate: TripCandidate) -> Binding<Bool> {
        Binding {
            viewModel.selectedIDs.contains(candidate.id)
        } set: { isOn in
            viewModel.setSelected(isOn, candidateID: candidate.id)
        }
    }

    /// "주소 · 좋아요 n". 별로가 더 많으면 "주소 · 별로 n". 주소가 없으면 반응 수만.
    private func detail(for candidate: TripCandidate) -> String {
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
        /// 시안 5.3: 머리와 목록 사이 20.
        static let sectionSpacing: CGFloat = 20
        static let rowTextSpacing: CGFloat = 2
        static let rowVerticalPadding: CGFloat = 4
        static let placeholderHeight: CGFloat = 120
        static let failureSpacing: CGFloat = 12
    }
}
