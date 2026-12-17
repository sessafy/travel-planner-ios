//
//  TripPlaceSuggestView.swift
//  Trip
//

import DesignSystem
import Domain
import SwiftUI

/// 동행자의 장소 제안(디자인 최종 7.5). 장소명·주소·메모를 받아 후보로 제안한다.
///
/// 같은 이름의 후보가 있으면 안내를 가운데 팝업(3.3 과 같은 모양)으로 띄운다. 팝업은 시스템 모달이 아닌 덮개라
/// "추가하기"는 바로 제안을 보낸다. 제안하면 이전 화면으로 돌아간다(`onAdded`).
public struct TripPlaceSuggestView: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다.
    public init(viewModel: TripCandidateFormViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    @State private var viewModel: TripCandidateFormViewModel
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
                    memoPlaceholder: String(localized: "같이 가고 싶은 이유를 적어주세요", bundle: .module),
                    style: .underline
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
            .padding(.top, Layout.ctaTopPadding)
            .padding(.bottom, Layout.ctaBottomPadding)
            .background(theme.colors.background)
        }
        .task { await viewModel.load() }
        .appPopup(item: duplicate) { candidate in
            TripCandidateDuplicateContent(
                candidate: candidate,
                onCancel: viewModel.cancelDuplicate,
                onConfirm: { Task { await viewModel.confirmDuplicate() } }
            )
        }
        .appAlert(
            String(localized: "요청을 처리하지 못했어요", bundle: .module),
            isPresented: isShowingFailure,
            message: viewModel.failure?.message
        )
    }

    /// 같은 이름 안내 팝업. 딤을 누르면 입력으로 돌아간다.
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
            AppIllustrationImage(.flag)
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
        static let ctaTopPadding: CGFloat = 8
        /// 하단 고정 버튼은 안전 영역 위 16pt(다른 화면과 같다).
        static let ctaBottomPadding: CGFloat = 16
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
