//
//  TripCancelConfirmationSheet.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI

/// 확정 취소 확인 시트(시안 86:2034).
///
/// "확정 취소"는 취소한 뒤에 시트를 닫는다(`onCancelled`). 실패하면 시트 안에 알림을 띄운다. 취소하는 중에는 닫지 못한다.
public struct TripCancelConfirmationSheet: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다.
    public init(viewModel: TripCancelConfirmationViewModel, router: any Routing) {
        _viewModel = State(initialValue: viewModel)
        self.router = router
    }

    @State private var viewModel: TripCancelConfirmationViewModel
    private let router: any Routing

    public var body: some View {
        AppFittedSheet {
            AppConfirmSheetLayout(
                title: String(localized: "확정을 취소할까요?", bundle: .module),
                // 시안 텍스트 노드가 잘려 있어 뒷부분은 계획에서 정한 문구로 끝맺는다.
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
                .buttonStyle(.appDestructive)
            }
            .disabled(viewModel.isCancelling)
        }
        .toolbar(.hidden, for: .navigationBar)
        .interactiveDismissDisabled(viewModel.isCancelling)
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
