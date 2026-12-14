//
//  TripCandidateAddSheet.swift
//  Trip
//

import DesignSystem
import Domain
import SwiftUI

/// 후보 직접 추가 시트(시안 86:1554). 장소명·주소·메모를 받는다.
///
/// "여행지 추가"를 누르면 같은 이름의 후보가 있는지 보고, 있으면 같은 시트 안에서 안내로 바꾼다.
/// 안내의 "추가하기"는 입력값 그대로 더하고 "취소"는 입력으로 돌아간다. 더하면 시트를 닫는다(`onAdded`).
public struct TripCandidateAddSheet: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다.
    public init(viewModel: TripCandidateFormViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    @State private var viewModel: TripCandidateFormViewModel
    @Environment(\.theme) private var theme

    public var body: some View {
        AppFittedSheet {
            if case let .duplicate(candidate) = viewModel.state {
                TripCandidateDuplicateContent(
                    candidate: candidate,
                    onCancel: viewModel.cancelDuplicate,
                    onConfirm: { Task { await viewModel.confirmDuplicate() } }
                )
            } else {
                form
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        // 보내는 중에 닫으면 늦게 온 성공(`onAdded`)이 그때 떠 있는 다른 시트를 닫는다.
        .interactiveDismissDisabled(viewModel.state == .submitting)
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

    private var form: some View {
        VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
            VStack(alignment: .leading, spacing: theme.metrics.spacing.sm) {
                Text(String(localized: "여행지 추가", bundle: .module))
                    .appText(\.titleSmall, color: \.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(String(localized: "장소 정보를 직접 입력해주세요.", bundle: .module))
                    .appText(\.bodyMedium, color: \.textSecondary)
            }

            TripPlaceFormFields(
                name: $viewModel.name,
                address: $viewModel.address,
                memo: $viewModel.memo,
                memoPlaceholder: String(localized: "같이 보고 싶은 이유를 적어주세요", bundle: .module)
            )

            TripCandidateSubmitButton(
                title: String(localized: "여행지 추가", bundle: .module),
                isLoading: !viewModel.hasLoaded,
                isEnabled: viewModel.canSubmit
            ) {
                Task { await viewModel.submit() }
            }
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

    private enum Layout {
        static let sectionSpacing: CGFloat = 24
    }
}
