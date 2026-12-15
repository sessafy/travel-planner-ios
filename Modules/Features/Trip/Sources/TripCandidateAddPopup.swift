//
//  TripCandidateAddPopup.swift
//  Trip
//

import DesignSystem
import Domain
import SwiftUI

/// 후보 직접 추가 팝업(디자인 최종 3.2). 장소명·주소·메모를 받는다. 가운데 팝업(`PresentationStyle.popup`)으로 뜬다.
///
/// "여행지 추가"를 누르면 같은 이름의 후보가 있는지 보고, 있으면 같은 팝업 안에서 안내(3.3)로 바꾼다.
/// 안내의 "추가하기"는 입력값 그대로 더하고 "취소"는 입력으로 돌아간다. 더하면 팝업을 닫는다(`onAdded`).
public struct TripCandidateAddPopup: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다.
    public init(viewModel: TripCandidateFormViewModel, onClose: @escaping () -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.onClose = onClose
    }

    @State private var viewModel: TripCandidateFormViewModel
    private let onClose: () -> Void

    public var body: some View {
        Group {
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
        // 후보 추가 요청 중에 닫히면 결과(다음 화면, 실패 안내)를 보일 곳이 사라진다.
        .popupDismissDisabled(viewModel.state == .submitting)
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
            TripPopupHeader(
                title: String(localized: "여행지 추가", bundle: .module),
                message: String(localized: "장소 정보를 직접 입력해주세요.", bundle: .module),
                onClose: onClose
            )
            .disabled(viewModel.state == .submitting)

            TripPlaceFormFields(
                name: $viewModel.name,
                address: $viewModel.address,
                memo: $viewModel.memo,
                memoPlaceholder: String(localized: "같이 보고 싶은 이유를 적어주세요", bundle: .module),
                style: .boxed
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
        /// 시안 3.2: 머리·입력·버튼 사이 24.
        static let sectionSpacing: CGFloat = 24
    }
}
