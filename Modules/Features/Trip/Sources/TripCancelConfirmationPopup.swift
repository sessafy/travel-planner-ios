//
//  TripCancelConfirmationPopup.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI

/// 확정 취소 확인 팝업(디자인 최종 5.9). 가운데 팝업으로 뜬다.
///
/// "확정 취소"는 취소한 뒤에 팝업을 닫는다(`onCancelled`). 실패하면 알림을 띄운다. 취소하는 중에는 버튼을 막는다.
public struct TripCancelConfirmationPopup: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다.
    public init(viewModel: TripCancelConfirmationViewModel, router: any Routing) {
        _viewModel = State(initialValue: viewModel)
        self.router = router
    }

    @State private var viewModel: TripCancelConfirmationViewModel
    private let router: any Routing

    public var body: some View {
        AppConfirmPopupLayout(
            title: String(localized: "확정을 취소할까요?", bundle: .module),
            message: String(
                localized: "'의견 받는 중'으로 돌아가요. 숨겨진 후보가 다시 보이고, 일정과 반응을 다시 수정할 수 있어요.",
                bundle: .module
            )
        ) {
            Button(String(localized: "닫기", bundle: .module)) { router.dismiss() }
                .buttonStyle(.appMuted)
            Button(String(localized: "확정 취소", bundle: .module)) {
                Task { await viewModel.cancelConfirmation() }
            }
            // 시안 5.9: 확정 취소는 보라 채움 버튼이다(삭제류 빨강이 아니다).
            .buttonStyle(.appPrimary(size: .sheet))
        }
        .disabled(viewModel.isCancelling)
        .alert(
            String(localized: "요청을 처리하지 못했어요", bundle: .module),
            isPresented: isShowingFailure,
            presenting: viewModel.failure
        ) { _ in
            Button(String(localized: "확인", bundle: .module), role: .cancel) {}
        } message: { failure in
            Text(failure.message)
        }
        // 확정 취소 요청 중에 닫히면 결과(다음 화면, 실패 안내)를 보일 곳이 사라진다.
        .popupDismissDisabled(viewModel.isCancelling)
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
}
