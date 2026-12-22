//
//  TripCandidateReactionView.swift
//  Trip
//

import DesignSystem
import Domain
import Navigation
import SwiftUI
import TripInterface

/// 초대받은 동행자가 후보 카드에 차례로 반응하는 화면(시안 86:2113)과 반응 완료(시안 86:2136).
///
/// 완료 통계가 방금 고른 반응으로 세어지므로 두 시안을 한 화면의 두 모드로 둔다(계획 D6).
/// 반응을 누르면 바로 다음 카드로 넘기고 뒤에서 저장한다. 실패하면 그 카드를 다시 보이고 알림을 띄운다.
public struct TripCandidateReactionView: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다.
    /// - Parameter onClose: 닫기를 눌렀을 때. 모달이면 모달을 닫고, 여행 상세 안이면 상세가 정한다.
    public init(viewModel: TripCandidateReactionViewModel, router: any Routing, onClose: @escaping () -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.router = router
        self.onClose = onClose
    }

    @State private var viewModel: TripCandidateReactionViewModel
    private let router: any Routing
    private let onClose: () -> Void

    /// 카드가 바뀌는 동안 `true`. 연속 탭이 아직 보지 않은 카드에 반응을 남기지 않게 막는다.
    @State private var isAdvancing = false
    @Environment(\.theme) private var theme

    private var session: TripReactionSession {
        viewModel.session
    }

    public var body: some View {
        Group {
            switch viewModel.state {
            case .loading:
                loadingContent
            case let .failed(error):
                failureContent(error)
            case .loaded:
                if session.isFinished {
                    finishedContent
                        .transition(.opacity)
                } else {
                    reactingContent
                        .transition(.opacity)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        // 초대 진입 위에 push 되지만 시안은 닫기만 있다.
        .navigationBarBackButtonHidden(true)
        .task { await viewModel.load() }
        .appAlert(
            String(localized: "요청을 처리하지 못했어요", bundle: .module),
            isPresented: isShowingFailure,
            message: viewModel.failure?.message
        )
    }

    // MARK: 읽는 중·실패

    private var loadingContent: some View {
        VStack(spacing: 0) {
            closeBar
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(theme.colors.background.ignoresSafeArea())
    }

    private func failureContent(_ error: TripError) -> some View {
        VStack(spacing: 0) {
            closeBar
            VStack(spacing: Layout.failureSpacing) {
                Text(error.message)
                    .appText(\.bodyMedium, color: \.textPrimary)
                    .multilineTextAlignment(.center)
                if error != .notFound {
                    Button(String(localized: "다시 시도", bundle: .module)) {
                        Task { await viewModel.load() }
                    }
                    .buttonStyle(.appPrimary(size: .large))
                }
            }
            .padding(.horizontal, Layout.horizontalPadding)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(theme.colors.background.ignoresSafeArea())
    }

    /// 저장이 끝나기를 기다리는 동안에는 진행 표시로 바뀐다.
    @ViewBuilder
    private var closeButton: some View {
        if viewModel.isClosing {
            ProgressView()
                .appMinimumHitTarget()
        } else {
            AppIconButton(
                icon: .close,
                accessibilityLabel: String(localized: "닫기", bundle: .module),
                action: close
            )
        }
    }

    private var closeBar: some View {
        HStack {
            closeButton
            Spacer()
        }
        .padding(.leading, Layout.topBarLeadingPadding)
    }

    // MARK: 반응 모드(7.2)

    private var reactingContent: some View {
        VStack(spacing: 0) {
            topBar
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text(viewModel.title)
                        .appText(\.caption, color: \.textSecondary)
                    Text(String(localized: "이 장소, 어때요?", bundle: .module))
                        .appText(\.titleLarge, color: \.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                        .padding(.top, Layout.titleSpacing)
                    if let candidate = session.current {
                        TripReactionCard(candidate: candidate)
                            .id(candidate.id)
                            .transition(.push(from: .trailing))
                            .padding(.top, Layout.cardTopPadding)
                    }
                    reactionButtons
                        .padding(.top, Layout.buttonsTopPadding)
                }
                .padding(.horizontal, Layout.horizontalPadding)
                .padding(.bottom, Layout.bottomPadding)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(theme.colors.background.ignoresSafeArea())
    }

    private var topBar: some View {
        HStack(spacing: Layout.topBarSpacing) {
            closeButton
            HStack(spacing: Layout.topBarSpacing) {
                ProgressView(value: Double(session.position), total: Double(max(session.total, 1)))
                    .progressViewStyle(.appLinear)
                Text(String(localized: "\(session.position)/\(session.total)", bundle: .module))
                    .appText(\.captionStrong, color: \.accentText)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                String(localized: "\(session.position)번째 후보, 총 \(session.total)개", bundle: .module)
            )
        }
        .padding(.leading, Layout.topBarLeadingPadding)
        .padding(.trailing, Layout.horizontalPadding)
    }

    /// 이미 남긴 반응(서버의 내 반응, "반응 수정하기"로 돌아온 경우)은 그 버튼에 체크로 보인다.
    private var reactionButtons: some View {
        let chosen = session.currentReaction
        return HStack(spacing: theme.metrics.spacing.sm) {
            Button { react(.dislike) } label: {
                reactionLabel(String(localized: "별로", bundle: .module), isChosen: chosen == .dislike)
            }
            .buttonStyle(.appSecondary(size: .large))
            .accessibilityAddTraits(chosen == .dislike ? .isSelected : [])
            Button { react(.like) } label: {
                reactionLabel(String(localized: "좋아요", bundle: .module), isChosen: chosen == .like)
            }
            .buttonStyle(.appPrimary(size: .large))
            .accessibilityAddTraits(chosen == .like ? .isSelected : [])
        }
        // `.disabled` 는 DS 버튼을 비활성 색으로 바꿔 넘길 때마다 깜빡인다. 색은 두고 탭만 막는다.
        .allowsHitTesting(!isAdvancing && !viewModel.isClosing)
    }

    @ViewBuilder
    private func reactionLabel(_ title: String, isChosen: Bool) -> some View {
        if isChosen {
            Label {
                Text(title)
            } icon: {
                Image(.checkmark)
                    .appIcon(\.sm)
            }
        } else {
            Text(title)
        }
    }

    // MARK: 완료 모드(7.4)

    private var hasCandidates: Bool {
        !session.candidates.isEmpty
    }

    private var finishedContent: some View {
        AppCompletionLayout(
            title: hasCandidates
                ? String(localized: "반응을 모두 남겼어요", bundle: .module)
                : String(localized: "아직 후보가 없어요", bundle: .module),
            subtitle: String(localized: "계획자가 일정을 확정하면\n같은 링크에서 확인할 수 있어요", bundle: .module),
            isClosing: viewModel.isClosing,
            onClose: close,
            illustration: {
                AppIllustrationImage(.camera)
                    .frame(width: Layout.doneIllustrationWidth, height: Layout.doneIllustrationHeight)
            },
            content: {
                VStack(spacing: Layout.statsNoticeSpacing) {
                    TripReactionStatsCard(tally: viewModel.tally)
                    Text(String(localized: "확정 전까지 반응을 바꿀 수 있어요", bundle: .module))
                        .appText(\.caption, color: \.textSecondary)
                }
            },
            actions: {
                Button(String(localized: "가고 싶은 장소 제안하기", bundle: .module), action: suggestPlace)
                    .buttonStyle(.appPrimary(size: .large))
                    .disabled(viewModel.isClosing)
                // 후보가 없으면 돌아갈 카드가 없어 숨긴다.
                if hasCandidates {
                    Button(String(localized: "반응 수정하기", bundle: .module)) {
                        withAnimation(.app(theme.metrics.duration.normal)) {
                            viewModel.restart()
                        }
                    }
                    .buttonStyle(.appSecondary(size: .large))
                    .disabled(viewModel.isClosing)
                }
            }
        )
        // 완료 모드가 나타날 때마다(반응 수정 뒤 다시 끝낸 경우 포함) 멤버 응답 인원을 다시 읽는다.
        .task { await viewModel.loadStatus() }
    }

    // MARK: 동작

    /// 카드를 바로 넘기고 저장은 뒤에서 한다. 전환이 끝날 때까지만 다음 탭을 막는다.
    private func react(_ reaction: TripReaction) {
        guard !isAdvancing else { return }
        isAdvancing = true
        withAnimation(.app(theme.metrics.duration.normal)) {
            _ = viewModel.react(reaction)
        } completion: {
            isAdvancing = false
        }
    }

    /// 저장 중인 반응이 끝난 뒤에 닫는다. 실패하면 닫지 않고 알림을 띄운다. 닫힌 뒤에는 실패를 알릴 곳이 없다.
    private func close() {
        Task {
            guard await viewModel.prepareToClose() else { return }
            onClose()
        }
    }

    private func suggestPlace() {
        router.push(TripRoute.suggestPlace(tripID: viewModel.tripID))
    }

    private var isShowingFailure: Binding<Bool> {
        Binding {
            viewModel.failure != nil
        } set: { isShowing in
            if !isShowing {
                viewModel.failure = nil
                if viewModel.isTripConfirmed {
                    onClose()
                }
            }
        }
    }

    private enum Layout {
        static let horizontalPadding: CGFloat = 20
        static let topBarLeadingPadding: CGFloat = 8
        static let topBarSpacing: CGFloat = 12
        static let titleSpacing: CGFloat = 4
        static let cardTopPadding: CGFloat = 20
        static let buttonsTopPadding: CGFloat = 20
        static let bottomPadding: CGFloat = 16
        static let doneIllustrationWidth: CGFloat = 130
        static let doneIllustrationHeight: CGFloat = 116
        static let statsNoticeSpacing: CGFloat = 16
        static let failureSpacing: CGFloat = 16
    }
}

#Preview {
    NavigationStack {
        TripCandidateReactionView(
            viewModel: TripCandidateReactionViewModel(
                tripID: TripDetailViewState.sample.id,
                tripRepository: PreviewTripRepository(),
                candidateRepository: PreviewTripRepository()
            ),
            router: Router(),
            onClose: {}
        )
    }
    .theme(.standard)
}
