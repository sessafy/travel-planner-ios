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
/// 읽는 동안 `expectedDayCount` 줄만큼 자리를 비워 둔다. 읽은 요약이 그보다 길면 그 안에서 스크롤해 팝업 크기를 지킨다.
/// "확정하기"는 확정한 뒤에만 팝업을 확정 완료 전체 화면으로 바꾼다(`onConfirmed`). 실패하면 알림을 띄운다.
public struct TripConfirmPopup: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다.
    /// - Parameters:
    ///   - expectedDayCount: 여행 날 수. 띄운 상세가 이미 읽은 값이다.
    ///   - expectsUnresponded: 아직 반응하지 않은 멤버가 있는지. 있으면 안내 한 줄의 자리도 비워 둔다.
    public init(
        viewModel: TripConfirmViewModel,
        expectedDayCount: Int,
        expectsUnresponded: Bool,
        router: any Routing
    ) {
        _viewModel = State(initialValue: viewModel)
        self.expectedDayCount = expectedDayCount
        self.expectsUnresponded = expectsUnresponded
        self.router = router
    }

    @State private var viewModel: TripConfirmViewModel
    private let expectedDayCount: Int
    private let expectsUnresponded: Bool
    private let router: any Routing

    @Environment(\.theme) private var theme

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
        .appAlert(
            String(localized: "요청을 처리하지 못했어요", bundle: .module),
            isPresented: isShowingFailure,
            message: viewModel.failure?.message
        )
        // 확정 요청 중에 닫히면 결과(다음 화면, 실패 안내)를 보일 곳이 사라진다.
        .popupDismissDisabled(viewModel.isConfirming)
    }

    @ViewBuilder
    private var summary: some View {
        switch viewModel.state {
        case .loading:
            reservedSummary
                .overlay { ProgressView() }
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
            reservedSummary
                .overlay(alignment: .top) {
                    ScrollView { loadedSummary }
                        .scrollBounceBehavior(.basedOnSize)
                }
        }
    }

    /// 요약 자리. 읽기 전후에 같은 높이를 차지하고 보이지 않는다.
    private var reservedSummary: some View {
        VStack(alignment: .leading, spacing: theme.metrics.spacing.xl) {
            AppSummaryCard {
                ForEach(0 ..< expectedDayCount, id: \.self) { _ in
                    AppKeyValueRow(title: Placeholder.blankLine, value: Placeholder.blankLine)
                }
            }
            if expectsUnresponded {
                unrespondedNotice(count: 1)
            }
        }
        .hidden()
    }

    private var loadedSummary: some View {
        // `AppConfirmPopupLayout` 이 상세 사이에 두는 간격과 같다.
        VStack(alignment: .leading, spacing: theme.metrics.spacing.xl) {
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
                unrespondedNotice(count: viewModel.unrespondedCount)
            }
        }
    }

    private func unrespondedNotice(count: Int) -> some View {
        Text(String(localized: "아직 반응하지 않은 동행자가 \(count)명 있어요", bundle: .module))
            .appText(\.caption, color: \.accentText)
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

    private enum Placeholder {
        /// 글 한 줄 높이만 차지한다. 빈 문자열은 높이가 없다.
        static let blankLine = " "
    }

    private enum Layout {
        static let failureSpacing: CGFloat = 12
    }
}
