//
//  TripCandidateEditPopup.swift
//  Trip
//

import DesignSystem
import Domain
import Navigation
import SwiftUI

/// 여행지 수정 팝업(디자인 최종 3.5). 계획자가 후보의 장소명·주소·메모를 고친다.
///
/// 열 때 후보를 읽어 채운다. 읽는 동안에도 입력칸 자리를 비워 두어 팝업 크기가 바뀌지 않는다.
/// "저장"은 고친 뒤에 팝업을 닫는다(`onSaved`). 실패하면 알림을 띄운다.
public struct TripCandidateEditPopup: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다.
    public init(viewModel: TripCandidateEditViewModel, router: any Routing) {
        _viewModel = State(initialValue: viewModel)
        self.router = router
    }

    @State private var viewModel: TripCandidateEditViewModel
    private let router: any Routing

    public var body: some View {
        VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
            TripPopupHeader(
                title: String(localized: "여행지 수정", bundle: .module),
                message: String(localized: "계획자만 수정할 수 있어요.", bundle: .module),
                onClose: router.dismiss
            )
            .disabled(viewModel.isSaving)
            content
        }
        .task { await viewModel.load() }
        .appAlert(
            String(localized: "요청을 처리하지 못했어요", bundle: .module),
            isPresented: isShowingFailure,
            message: viewModel.failure?.message
        )
        // 후보 수정 요청 중에 닫히면 결과(다음 화면, 실패 안내)를 보일 곳이 사라진다.
        .popupDismissDisabled(viewModel.isSaving)
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .loading:
            form
                .hidden()
                .overlay { ProgressView() }
        case let .failed(error):
            form
                .hidden()
                .overlay { failure(error) }
        case .loaded:
            form
        }
    }

    private func failure(_ error: TripError) -> some View {
        VStack(spacing: Layout.failureSpacing) {
            Text(error.message)
                .appText(\.bodyMedium, color: \.textPrimary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
            if error != .candidateNotFound {
                Button(String(localized: "다시 시도", bundle: .module)) {
                    Task { await viewModel.load() }
                }
                .buttonStyle(.appPrimary(size: .large))
            }
        }
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
            TripPlaceFormFields(
                name: $viewModel.name,
                address: $viewModel.address,
                memo: $viewModel.memo,
                memoPlaceholder: String(localized: "같이 보고 싶은 이유를 적어주세요", bundle: .module)
            )
            .disabled(viewModel.isSaving)
            Button(String(localized: "저장", bundle: .module)) {
                Task { await viewModel.save() }
            }
            .buttonStyle(.appPrimary(size: .large))
            .disabled(!viewModel.canSave)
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
        /// 시안 3.5: 머리·입력·버튼 사이 24. 추가 팝업(3.2)과 같다.
        static let sectionSpacing: CGFloat = 24
        static let failureSpacing: CGFloat = 12
    }
}
