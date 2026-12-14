//
//  TripPlaceSuggestView.swift
//  Trip
//

import DesignSystem
import Domain
import SwiftUI

/// 동행자의 장소 제안(시안 86:2187). 장소명·주소·메모를 받아 후보로 제안한다.
///
/// 같은 이름의 후보가 있으면 안내 시트를 띄운다. "추가하기"는 시트가 다 닫힌 뒤 제안을 보내
/// 실패 알림이 닫히는 시트와 겹치지 않게 한다. 제안하면 이전 화면으로 돌아간다(`onAdded`).
public struct TripPlaceSuggestView: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다.
    public init(viewModel: TripCandidateFormViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    @State private var viewModel: TripCandidateFormViewModel
    /// 같은 이름 안내에서 "추가하기"를 눌렀다. 시트가 닫힌 뒤(`onDismiss`) 제안을 보낸다.
    @State private var confirmsDuplicate = false
    @Environment(\.theme) private var theme

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
                header
                TripPlaceFormFields(
                    name: $viewModel.name,
                    address: $viewModel.address,
                    memo: $viewModel.memo,
                    addressPlaceholder: String(localized: "주소를 입력해주세요", bundle: .module),
                    memoPlaceholder: String(localized: "같이 가고 싶은 이유를 적어주세요", bundle: .module)
                )
                Text(String(localized: "제안한 후보는 계획자만 수정·삭제할 수 있어요", bundle: .module))
                    .appText(\.caption, color: \.textSecondary)
            }
            .padding(.horizontal, Layout.horizontalPadding)
            .padding(.top, Layout.topPadding)
            .padding(.bottom, Layout.bottomPadding)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(theme.colors.background.ignoresSafeArea())
        .navigationTitle(String(localized: "장소 제안", bundle: .module))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarRole(.editor)
        // 보내는 중에 떠나면 늦게 온 성공이 그때 맨 위 화면을 닫는다. 버튼을 숨기면 스와이프 뒤로 가기도 꺼진다.
        .navigationBarBackButtonHidden(viewModel.state == .submitting)
        .safeAreaInset(edge: .bottom) {
            TripCandidateSubmitButton(
                title: String(localized: "제안하기", bundle: .module),
                isLoading: !viewModel.hasLoaded,
                isEnabled: viewModel.canSubmit
            ) {
                Task { await viewModel.submit() }
            }
            .padding(.horizontal, Layout.horizontalPadding)
            .padding(.vertical, Layout.ctaVerticalPadding)
            .background(theme.colors.background)
        }
        .task { await viewModel.load() }
        .sheet(item: duplicate, onDismiss: startConfirmedDuplicate) { candidate in
            AppFittedSheet {
                TripCandidateDuplicateContent(
                    candidate: candidate,
                    onCancel: viewModel.cancelDuplicate,
                    onConfirm: {
                        confirmsDuplicate = true
                        viewModel.cancelDuplicate()
                    }
                )
            }
        }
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

    /// 같은 이름 안내 시트. 내리면 입력으로 돌아간다.
    private var duplicate: Binding<TripCandidate?> {
        Binding {
            if case let .duplicate(candidate) = viewModel.state {
                candidate
            } else {
                nil
            }
        } set: { candidate in
            if candidate == nil {
                viewModel.cancelDuplicate()
            }
        }
    }

    /// 안내에서 "추가하기"를 눌렀으면 시트가 다 닫힌 지금 제안을 보낸다. 화면 수명과 분리하려고 Task 로 부른다.
    private func startConfirmedDuplicate() {
        guard confirmsDuplicate else { return }
        confirmsDuplicate = false
        Task { await viewModel.confirmDuplicate() }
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

    private var header: some View {
        HStack(alignment: .top, spacing: theme.metrics.spacing.md) {
            VStack(alignment: .leading, spacing: Layout.titleSpacing) {
                Text(String(localized: "가고 싶은 곳을\n제안해주세요", bundle: .module))
                    .appText(\.titleLarge, color: \.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(String(localized: "제안한 장소도 모두의 반응을 받아요", bundle: .module))
                    .appText(\.caption, color: \.textSecondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            AppIllustrationPlaceholder()
                .frame(width: Layout.illustrationWidth, height: Layout.illustrationHeight)
        }
    }

    private enum Layout {
        static let horizontalPadding: CGFloat = 20
        static let topPadding: CGFloat = 16
        static let bottomPadding: CGFloat = 16
        static let sectionSpacing: CGFloat = 24
        static let titleSpacing: CGFloat = 8
        static let illustrationWidth: CGFloat = 84
        static let illustrationHeight: CGFloat = 68
        static let ctaVerticalPadding: CGFloat = 8
    }
}

#Preview {
    NavigationStack {
        TripPlaceSuggestView(
            viewModel: TripCandidateFormViewModel(
                tripID: TripDetailViewState.sample.id,
                candidateRepository: PreviewTripRepository(),
                onAdded: {}
            )
        )
    }
    .theme(.standard)
}
