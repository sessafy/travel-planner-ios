//
//  TripEditView.swift
//  Trip
//

import DesignSystem
import Domain
import SwiftUI

/// 여행 수정. 이름과 기간만 바꿀 수 있고 지역은 읽기 전용이다.
///
/// 기간을 줄이거나 옮기면 저장 전에 범위 밖 일정이 지워진다는 확인 시트를 띄운다.
/// 확정된 여행은 안내를 보이고 저장을 막는다. 저장한 뒤의 이동은 띄운 쪽이 한다(`TripEditViewModel.onSaved`).
public struct TripEditView: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다. 다시 그려지며 새로 받은 값은 버린다.
    public init(viewModel: TripEditViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    @State private var viewModel: TripEditViewModel
    @State private var isShowingShrinkWarning = false
    /// 경고 시트에서 "바꾸기"를 눌렀다. 시트가 다 닫힌 뒤(`onDismiss`) 저장해, 즉시 실패해도 알림이 닫히는 시트와
    /// 겹치지 않는다(결정 T9 와 같은 방식).
    @State private var savesAfterWarning = false
    @Environment(\.theme) private var theme

    public var body: some View {
        Group {
            if let original = viewModel.original {
                form(original)
            } else if let failure = viewModel.loadFailure {
                failureBody(failure)
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(theme.colors.background.ignoresSafeArea())
        .navigationTitle(String(localized: "여행 수정", bundle: .module))
        .navigationBarTitleDisplayMode(.inline)
        // 저장 중에 떠나면 늦게 온 성공이 그때 맨 위 화면을 닫는다. 버튼을 숨기면 스와이프 뒤로 가기도 꺼진다.
        .navigationBarBackButtonHidden(viewModel.isSaving)
        .task { await viewModel.load() }
        .sheet(isPresented: $isShowingShrinkWarning, onDismiss: saveAfterWarningIfNeeded) {
            shrinkWarning
        }
        .alert(
            String(localized: "저장하지 못했어요", bundle: .module),
            isPresented: isShowingFailure,
            presenting: viewModel.failure
        ) { _ in
            Button(String(localized: "확인", bundle: .module), role: .cancel) {}
        } message: { failure in
            Text(failure.message)
        }
    }

    private func form(_ original: TripDetail) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
                if let lockNotice {
                    AppInlineNotice(text: lockNotice)
                }
                TripNameField(name: $viewModel.name, isTooLong: viewModel.isNameTooLong)
                VStack(alignment: .leading, spacing: Layout.labelSpacing) {
                    Text(String(localized: "지역", bundle: .module))
                        .appText(\.caption, color: \.textSecondary)
                    Text(original.region.fullName)
                        .appText(\.bodyLarge, color: \.textPrimary)
                    Text(String(localized: "지역은 바꿀 수 없어요", bundle: .module))
                        .appText(\.caption, color: \.textSecondary)
                }
                TripDateFields(
                    startDate: viewModel.startDate,
                    endDate: viewModel.endDate,
                    today: viewModel.today,
                    calendar: viewModel.calendar,
                    onChangeStart: viewModel.setStartDate,
                    onChangeEnd: viewModel.setEndDate
                )
            }
            .padding(.horizontal, Layout.horizontalPadding)
            .padding(.top, Layout.topPadding)
            .padding(.bottom, Layout.bottomPadding)
            // 수정할 수 없는 여행과 저장 중에는 칸을 잠근다. 스크롤은 막지 않는다.
            .disabled(lockNotice != nil || viewModel.isSaving)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            Button(action: saveTapped) {
                if viewModel.isSaving {
                    ProgressView()
                } else {
                    Text(String(localized: "저장", bundle: .module))
                }
            }
            .buttonStyle(.appPrimary(size: .large))
            .disabled(!viewModel.canSave)
            .padding(.horizontal, Layout.footerHorizontalPadding)
            .padding(.vertical, Layout.footerVerticalPadding)
            .background(theme.colors.background)
        }
    }

    /// 수정할 수 없는 이유. 확정된 여행과 이미 시작한 여행이다.
    private var lockNotice: String? {
        if viewModel.isConfirmed {
            String(localized: "확정된 여행은 수정할 수 없어요. 확정을 취소한 뒤 수정해주세요", bundle: .module)
        } else if viewModel.hasStarted {
            String(localized: "이미 시작한 여행은 수정할 수 없어요", bundle: .module)
        } else {
            nil
        }
    }

    private func failureBody(_ error: TripError) -> some View {
        VStack(spacing: Layout.failureSpacing) {
            Text(error.message)
                .appText(\.bodyMedium, color: \.textPrimary)
                .multilineTextAlignment(.center)
            Button(String(localized: "다시 시도", bundle: .module)) {
                Task { await viewModel.load() }
            }
            .buttonStyle(.appPrimary(size: .large))
        }
        .padding(.horizontal, Layout.horizontalPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var shrinkWarning: some View {
        AppFittedSheet {
            AppConfirmSheetLayout(
                title: String(localized: "기간을 바꿀까요?", bundle: .module),
                message: shrinkWarningMessage
            ) {
                Button(String(localized: "닫기", bundle: .module)) { isShowingShrinkWarning = false }
                    .buttonStyle(.appMuted)
                Button(String(localized: "바꾸기", bundle: .module)) {
                    savesAfterWarning = true
                    isShowingShrinkWarning = false
                }
                .buttonStyle(.appDestructive)
            }
        }
    }

    /// 지워질 DAY 를 알면 "DAY 3 일정이 지워져요." 처럼 짚는다. 일정을 못 읽었으면 일반 안내다(결정 S7).
    private var shrinkWarningMessage: String {
        guard let days = TripCandidateDayText.text(for: viewModel.removedDays) else {
            return String(localized: "바뀐 기간 밖의 날짜에 넣은 일정은 지워져요.", bundle: .module)
        }
        return String(localized: "\(days) 일정이 지워져요.", bundle: .module)
    }

    private func saveTapped() {
        if viewModel.requiresShrinkWarning {
            isShowingShrinkWarning = true
        } else {
            save()
        }
    }

    private func saveAfterWarningIfNeeded() {
        guard savesAfterWarning else { return }
        savesAfterWarning = false
        save()
    }

    /// 화면 수명과 분리한다. 저장 중에 화면이 사라져도 요청을 취소하지 않는다.
    private func save() {
        Task { await viewModel.save() }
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
        static let horizontalPadding: CGFloat = 24
        static let topPadding: CGFloat = 12
        static let bottomPadding: CGFloat = 16
        static let sectionSpacing: CGFloat = 28
        static let labelSpacing: CGFloat = 8
        static let failureSpacing: CGFloat = 16
        static let footerHorizontalPadding: CGFloat = 20
        static let footerVerticalPadding: CGFloat = 8
    }
}

#Preview {
    NavigationStack {
        TripEditView(viewModel: TripEditViewModel(
            id: TripID(1),
            tripRepository: PreviewTripRepository(),
            scheduleRepository: PreviewTripRepository(),
            onSaved: {}
        ))
    }
    .theme(.standard)
}
