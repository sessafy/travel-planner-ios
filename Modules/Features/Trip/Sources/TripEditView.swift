//
//  TripEditView.swift
//  Trip
//

import DesignSystem
import Domain
import SwiftUI

/// 여행 정보 수정(Figma「디자인 최종」26_6.2). 이름과 기간만 바꿀 수 있고 지역은 잠긴 두 칸으로 보인다.
///
/// 기간을 줄이거나 옮기면 저장 전에 범위 밖 일정이 지워진다는 확인 팝업을 띄운다.
/// 확정된 여행은 안내를 보이고 저장을 막는다. 저장한 뒤의 이동은 띄운 쪽이 한다(`TripEditViewModel.onSaved`).
public struct TripEditView: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다. 다시 그려지며 새로 받은 값은 버린다.
    public init(viewModel: TripEditViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    @State private var viewModel: TripEditViewModel
    @State private var isShowingShrinkWarning = false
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
        .navigationTitle(String(localized: "여행 정보 수정", bundle: .module))
        .navigationBarTitleDisplayMode(.inline)
        // 저장 중에 떠나면 늦게 온 성공이 그때 맨 위 화면을 닫는다. 버튼을 숨기면 스와이프 뒤로 가기도 꺼진다.
        .navigationBarBackButtonHidden(viewModel.isSaving)
        .task { await viewModel.load() }
        // 팝업은 시스템 모달이 아니라 덮개라 닫히는 중에 알림을 띄워도 겹치지 않는다. 바로 저장한다.
        .appPopup(isPresented: $isShowingShrinkWarning) {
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
                region(TripRegionNames(original.region))
                TripDateFields(
                    startDate: viewModel.startDate,
                    endDate: viewModel.endDate,
                    today: viewModel.today,
                    calendar: viewModel.calendar,
                    onChangeStart: viewModel.setStartDate,
                    onChangeEnd: viewModel.setEndDate,
                    hint: .edit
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
            .padding(.top, Layout.footerTopPadding)
            .padding(.bottom, Layout.footerBottomPadding)
            .background(theme.colors.background)
        }
    }

    /// 지역. 바꿀 수 없어 만들기와 같은 두 칸을 흐리게 잠가 보인다.
    private func region(_ names: TripRegionNames) -> some View {
        VStack(alignment: .leading, spacing: Layout.labelSpacing) {
            HStack(alignment: .firstTextBaseline) {
                Text(String(localized: "지역", bundle: .module))
                    .appText(\.caption, color: \.textSecondary)
                Spacer(minLength: Layout.labelSpacing)
                Label {
                    Text(String(localized: "바꿀 수 없어요", bundle: .module))
                } icon: {
                    Image(.lock)
                        .appIcon(\.xs, weight: .regular)
                }
                .labelStyle(.titleAndIcon)
                .appText(\.caption, color: \.textTertiary)
            }
            HStack(spacing: Layout.fieldGap) {
                lockedField(names.province)
                lockedField(names.city)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(localized: "지역, \(names.province) \(names.city), 바꿀 수 없어요", bundle: .module))
    }

    /// 잠긴 지역 칸. 선택 칸(`AppUnderlineSelectField`)과 같은 높이·밑줄에 글자만 흐리다.
    private func lockedField(_ value: String) -> some View {
        Text(value)
            .appText(\.bodyLarge, color: \.textTertiary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, Layout.lockedFieldVerticalPadding)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(theme.colors.border)
                    .frame(height: theme.metrics.border.regular)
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
        AppConfirmPopupLayout(
            title: String(localized: "기간을 바꿀까요?", bundle: .module),
            message: shrinkWarningMessage
        ) {
            Button(String(localized: "닫기", bundle: .module)) { isShowingShrinkWarning = false }
                .buttonStyle(.appMuted)
            Button(String(localized: "바꾸기", bundle: .module)) {
                isShowingShrinkWarning = false
                save()
            }
            .buttonStyle(.appDestructive)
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
        static let labelSpacing: CGFloat = 6
        static let fieldGap: CGFloat = 16
        /// `AppUnderlineSelectField` 의 칸 높이 40(글자 23 + 위아래 8.5)과 맞춘다.
        static let lockedFieldVerticalPadding: CGFloat = 8.5
        static let failureSpacing: CGFloat = 16
        static let footerHorizontalPadding: CGFloat = 20
        static let footerTopPadding: CGFloat = 8
        /// 안전 영역 위 여백. 디자인 최종보다 조금 넉넉하게 둔다.
        static let footerBottomPadding: CGFloat = 16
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
