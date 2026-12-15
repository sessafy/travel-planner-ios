//
//  TripConfirmPopup.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI

/// 일정 확정 확인 팝업(디자인 최종 5.4). 날짜별 장소 수와 아직 반응하지 않은 동행자 수를 보여 준다.
///
/// 일정과 반응 현황은 `TripConfirmViewModel` 이 읽는다. 모든 날이 비었으면 "확정하기"를 막고 안내한다.
/// "확정하기"는 확정한 뒤에만 팝업을 확정 완료 전체 화면으로 바꾼다(`onConfirmed`). 실패하면 알림을 띄운다.
public struct TripConfirmPopup: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다.
    public init(viewModel: TripConfirmViewModel, router: any Routing) {
        _viewModel = State(initialValue: viewModel)
        self.router = router
    }

    @State private var viewModel: TripConfirmViewModel
    private let router: any Routing

    public var body: some View {
        AppConfirmPopupLayout(
            title: String(localized: "여행 계획을 확정할까요?", bundle: .module),
            message: String(
                localized: "확정하면 일정·후보·반응을 수정할 수 없고, 일정에 없는 후보는 숨겨져요.",
                bundle: .module
            )
        ) {
            summary
        } actions: {
            Button(String(localized: "취소", bundle: .module)) { router.dismiss() }
                .buttonStyle(.appMuted)
                .disabled(viewModel.isConfirming)
            Button(String(localized: "확정하기", bundle: .module)) {
                Task { await viewModel.confirm() }
            }
            .buttonStyle(.appPrimary(size: .sheet))
            .disabled(!viewModel.canConfirm)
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
        // 확정 요청 중에 닫히면 결과(다음 화면, 실패 안내)를 보일 곳이 사라진다.
        .popupDismissDisabled(viewModel.isConfirming)
    }

    @ViewBuilder
    private var summary: some View {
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
                .buttonStyle(.appSecondary(size: .large))
            }
        case .loaded:
            AppSummaryCard {
                ForEach(viewModel.days) { day in
                    AppKeyValueRow(
                        title: String(localized: "\(day.title) \(day.dateText)", bundle: .module),
                        value: String(localized: "\(day.places.count)곳", bundle: .module)
                    )
                }
            }
            if viewModel.isScheduleEmpty {
                Text(String(localized: "일정이 모두 비어 있어요 · 장소를 넣어야 확정할 수 있어요", bundle: .module))
                    .appText(\.caption, color: \.accentText)
            } else if viewModel.unrespondedCount > 0 {
                Text(String(
                    localized: "아직 반응하지 않은 동행자가 \(viewModel.unrespondedCount)명 있어요",
                    bundle: .module
                ))
                .appText(\.caption, color: \.accentText)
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
        static let placeholderHeight: CGFloat = 80
        static let failureSpacing: CGFloat = 12
    }
}
