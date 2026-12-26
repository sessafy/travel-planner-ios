//
//  TripDetailView.swift
//  Trip
//

import DesignSystem
import Domain
import Navigation
import SwiftUI
import TripInterface

/// 여행 상세 화면. 헤더, 상단 탭(후보·반응 현황·일정), 탭별 내용과 하단 CTA.
///
/// 여행은 `TripDetailViewModel` 이 읽는다. 처음 읽는 동안은 진행 표시를, 실패하면 다시 시도 버튼을 그린다.
/// 동행자가 반응하지 않은 후보가 있으면 후보 반응 화면을 먼저 보이고, 다 남긴 뒤 닫으면 상세를 보인다.
/// "더보기" 는 내 역할에 맞는 항목(수정·삭제·나가기)을 보인다. 삭제·나가기 확인은 라우터 모달이 아니라
/// 이 화면이 직접 팝업으로 띄운다(계획 D7). 팝업은 루트 팝업 층에 그려져 내비게이션 바까지 덮는다. 그 밖의 시트와 완료 화면은 `router` 로 띄운다.
public struct TripDetailView: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다. 다시 그려지며 새로 받은 값은 버린다.
    public init(viewModel: TripDetailViewModel, router: any Routing) {
        _viewModel = State(initialValue: viewModel)
        self.router = router
    }

    @State private var viewModel: TripDetailViewModel
    private let router: any Routing

    /// 띄운 삭제·나가기 확인 팝업.
    @State private var confirmation: TripDetailMenuItem?
    @Environment(\.theme) private var theme

    public var body: some View {
        Group {
            switch viewModel.state {
            case .loading:
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case let .failed(error):
                TripDetailFailureView(error: error) {
                    Task { await viewModel.load() }
                }
            case let .loaded(state, _):
                if let pendingReaction = viewModel.pendingReaction {
                    TripCandidateReactionView(
                        viewModel: pendingReaction,
                        router: router,
                        onClose: closeReactions
                    )
                } else {
                    TripDetailContent(
                        state: state,
                        router: router,
                        menuItems: viewModel.menuItems,
                        isMenuDisabled: viewModel.isClosing,
                        reactingCandidateIDs: viewModel.reactingCandidateIDs,
                        reactionRollbackCount: viewModel.reactionRollbackCount,
                        onSelectMenuItem: select,
                        onReact: react,
                        scheduleReorder: scheduleReorder,
                        refresh: { await viewModel.refresh() }
                    )
                }
            }
        }
        .background(theme.colors.background.ignoresSafeArea())
        .toolbarRole(.editor)
        // 삭제·나가기 중에 떠나면 늦게 온 성공이 그때 맨 위 화면을 닫는다. 버튼을 숨기면 스와이프 뒤로 가기도 꺼진다.
        .navigationBarBackButtonHidden(viewModel.isClosing)
        .task { await viewModel.load() }
        .task { await viewModel.observeChanges() }
        // 가운데 팝업(27_6.3·35_7.8)은 시스템 모달이 아니라 덮개라, 닫자마자 변경을 시작해도 실패 알림과 겹치지 않는다.
        .appPopup(item: $confirmation) { item in
            confirmationPopup(for: item)
        }
        .appAlert(
            String(localized: "요청을 처리하지 못했어요", bundle: .module),
            isPresented: isShowingFailure,
            message: viewModel.failure?.message
        )
    }

    @ViewBuilder
    private func confirmationPopup(for item: TripDetailMenuItem) -> some View {
        switch item {
        case .delete:
            TripDeleteConfirmationPopup(
                counts: { [viewModel] in Self.deleteCounts(viewModel.state) },
                onConfirm: { confirm(.delete) },
                onCancel: { confirmation = nil }
            )
        case .leave:
            TripLeaveConfirmationPopup(
                onConfirm: { confirm(.leave) },
                onCancel: { confirmation = nil }
            )
        case .edit:
            // 수정은 팝업이 아니라 push 다(`select(_:)`). 이 팝업은 띄우지 않는다.
            EmptyView()
        }
    }

    /// 삭제 확인 팝업의 요약(후보·멤버 수). 메뉴는 읽은 뒤에만 보이므로 팝업이 뜰 때는 늘 읽은 상태다.
    /// 팝업이 `body` 에서 이 함수로 수를 읽어, 띄운 뒤 새로 고친 수도 반영한다(결정 D2). 테스트가 부른다.
    static func deleteCounts(_ state: TripDetailLoadState) -> TripDeleteConfirmationPopup.Counts {
        guard case let .loaded(loaded, _) = state else { return .init(candidates: 0, members: 0) }
        return .init(candidates: loaded.candidates.count, members: loaded.members.count)
    }

    /// 먼저 보인 후보 반응의 닫기. 모두 반응했거나 그사이 확정됐으면 상세를 보이고, 반응할 후보가 남았으면 이전 화면으로 돌아간다.
    private func closeReactions() {
        guard let pendingReaction = viewModel.pendingReaction else { return }
        guard pendingReaction.canShowTrip else {
            router.pop()
            return
        }
        withAnimation(.app(theme.metrics.duration.normal)) {
            _ = viewModel.finishReactions()
        }
    }

    private func select(_ item: TripDetailMenuItem) {
        switch item {
        case .edit:
            router.push(TripRoute.edit(id: viewModel.id))
        case .delete, .leave:
            confirmation = item
        }
    }

    /// 반응 저장은 버튼이 부르는 변경이라 화면 수명과 분리된 Task 에서 돈다(`startReaction`).
    private func react(_ candidate: TripCandidate, _ reaction: TripReaction?) {
        viewModel.startReaction(candidateID: candidate.id, reaction: reaction)
    }

    /// 일정 순서 바꾸기·빼기. 순서 저장은 화면 수명과 분리된 Task 에서 돈다(`startReorder`).
    /// 빼기는 확인 팝업을 띄우기만 한다. 팝업이 뺀 뒤 변경 알림으로 다시 읽는다.
    private var scheduleReorder: TripScheduleList.ReorderActions {
        TripScheduleList.ReorderActions(
            isLocked: viewModel.isReorderingSchedule,
            onReorder: { [viewModel] day, itemIDs in
                viewModel.startReorder(day: day, itemIDs: itemIDs)
            },
            onRemove: { [viewModel, router] place in
                router.present(
                    TripRoute.removeScheduleItem(tripID: viewModel.id, itemID: place.id, placeName: place.name),
                    style: .popup
                )
            },
            onMove: { [viewModel] day, itemID, offset in
                viewModel.moveScheduleItem(day: day, itemID: itemID, by: offset)
            }
        )
    }

    /// 팝업을 닫고 변경을 시작한다. 화면 수명과 분리하려고 `.task` 가 아닌 Task 로 부른다.
    private func confirm(_ item: TripDetailMenuItem) {
        confirmation = nil
        switch item {
        case .delete:
            Task { await viewModel.delete() }
        case .leave:
            Task { await viewModel.leave() }
        case .edit:
            // 수정은 확인 팝업을 거치지 않는다(`select(_:)`).
            break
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

/// 여행을 읽은 뒤의 상세 본문. 하위 뷰는 표시 값(`TripDetailViewState`)만 받는다.
///
/// 반응·선택 날짜 `@State` 는 읽은 값으로 이 뷰의 init 에서 초기화한다. 로드 전후로 어긋나지 않도록
/// 로드된 뒤에만 만들어지는 이 뷰에 둔다. 다시 읽어 후보·일정이 바뀌면 `onChange` 로 맞춘다.
private struct TripDetailContent: View {
    init(
        state: TripDetailViewState,
        router: any Routing,
        menuItems: [TripDetailMenuItem],
        isMenuDisabled: Bool,
        reactingCandidateIDs: Set<TripCandidate.ID>,
        reactionRollbackCount: Int,
        onSelectMenuItem: @escaping (TripDetailMenuItem) -> Void,
        onReact: @escaping (TripCandidate, TripReaction?) -> Void,
        scheduleReorder: TripScheduleList.ReorderActions,
        refresh: @escaping () async -> Void
    ) {
        self.state = state
        self.router = router
        self.menuItems = menuItems
        self.isMenuDisabled = isMenuDisabled
        self.reactingCandidateIDs = reactingCandidateIDs
        self.reactionRollbackCount = reactionRollbackCount
        self.onSelectMenuItem = onSelectMenuItem
        self.onReact = onReact
        self.scheduleReorder = scheduleReorder
        self.refresh = refresh
        _reactions = State(initialValue: Self.reactions(of: state.candidates))
        _selectedDayID = State(initialValue: state.scheduleDays.first?.id)
    }

    private let state: TripDetailViewState
    private let router: any Routing
    private let menuItems: [TripDetailMenuItem]
    private let isMenuDisabled: Bool
    private let reactingCandidateIDs: Set<TripCandidate.ID>
    private let reactionRollbackCount: Int
    private let onSelectMenuItem: (TripDetailMenuItem) -> Void
    private let onReact: (TripCandidate, TripReaction?) -> Void
    private let scheduleReorder: TripScheduleList.ReorderActions
    private let refresh: () async -> Void

    @State private var tab = TripDetailTab.candidates
    // 탭 내용은 `switch` 로 갈아 끼워 탭을 바꿀 때마다 새로 만들어진다.
    // 화면 수명 동안 남아야 하는 선택은 여기 두고 바인딩으로 넘긴다. 일정이 비어 날이 없으면 날짜 선택은 `nil` 이다.
    @State private var reactions: [TripCandidate.ID: TripReaction]
    @State private var selectedDayID: TripScheduleDay.ID?
    @Environment(\.theme) private var theme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                TripDetailHeader(state: state)
                    .padding(.top, Layout.headerTopPadding)
                    .padding(.horizontal, Layout.horizontalPadding)
                // 탭 밑줄은 화면 끝까지 닿는다(시안).
                AppUnderlineTabs(tabs: tabs, selection: $tab)
                    .padding(.top, Layout.tabsTopPadding)
                content
                    .padding(.top, Layout.contentTopPadding)
                    .padding(.horizontal, Layout.horizontalPadding)
            }
            .padding(.bottom, Layout.bottomPadding)
        }
        .refreshable { await refresh() }
        // 다시 읽어 후보·일정이 바뀌면 init 에서 한 번 정한 선택을 맞춘다. 사라진 날짜를 고른 채 남지 않게 한다.
        .onChange(of: state.scheduleDays.map(\.id)) { _, dayIDs in
            if selectedDayID.map(dayIDs.contains) != true {
                selectedDayID = dayIDs.first
            }
        }
        .onChange(of: state.candidates) {
            resyncReactions()
        }
        // 반응 저장이 실패하면 먼저 바꿔 보인 칩을 읽은 값으로 되돌린다. 다시 읽은 값이 같으면 위 onChange 가 돌지 않는다.
        .onChange(of: reactionRollbackCount) {
            resyncReactions()
        }
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button(String(localized: "동행자 초대", bundle: .module), action: presentInvite)
                    .buttonStyle(.appCapsule)
                moreMenu
            }
        }
        .safeAreaInset(edge: .bottom) {
            cta
        }
    }

    /// 칩 선택을 읽은 값으로 맞춘다. 저장 중인 후보는 화면 값을 둔다.
    ///
    /// 다른 후보의 저장 성공으로 다시 읽은 값에는 아직 저장 중인 후보의 새 반응이 없다. 덮으면 그 칩이 꺼졌다가
    /// 저장이 끝나 다시 읽을 때 켜진다. 실패한 후보는 `saveReaction` 이 저장 중 목록에서 먼저 빼므로 여기서 되돌아간다.
    private func resyncReactions() {
        var next = Self.reactions(of: state.candidates)
        for id in reactingCandidateIDs {
            next[id] = reactions[id]
        }
        reactions = next
    }

    /// 후보별 내 반응. 서버 값이 기준이라 다시 읽으면 덮어쓴다.
    private static func reactions(of candidates: [TripCandidate]) -> [TripCandidate.ID: TripReaction] {
        candidates.reduce(into: [:]) { result, candidate in
            result[candidate.id] = candidate.myReaction
        }
    }

    private var moreMenu: some View {
        Menu {
            ForEach(menuItems) { item in
                Button(item.title, role: item.isDestructive ? .destructive : nil) {
                    onSelectMenuItem(item)
                }
            }
        } label: {
            Image(.more)
                .appIcon(\.md)
                .foregroundStyle(theme.colors.textPrimary)
        }
        .disabled(menuItems.isEmpty || isMenuDisabled)
        .accessibilityLabel(String(localized: "더보기", bundle: .module))
    }

    private var tabs: [AppUnderlineTab<TripDetailTab>] {
        [
            AppUnderlineTab(
                value: .candidates,
                title: String(localized: "후보 \(state.candidates.count)", bundle: .module)
            ),
            AppUnderlineTab(value: .reactions, title: String(localized: "반응 현황", bundle: .module)),
            AppUnderlineTab(value: .schedule, title: String(localized: "일정", bundle: .module)),
        ]
    }

    @ViewBuilder
    private var content: some View {
        switch tab {
        case .candidates:
            TripCandidateList(
                candidates: state.candidates,
                reactions: $reactions,
                reactingIDs: reactingCandidateIDs,
                onReact: onReact,
                onMore: { candidate in
                    router.present(
                        TripRoute.candidateMenu(
                            tripID: state.id,
                            candidateID: candidate.id,
                            placeName: candidate.name
                        ),
                        style: .popup
                    )
                },
                isEditable: !isConfirmed,
                canEdit: state.isPlanner
            )
        case .reactions:
            TripReactionSummaryView(state: state, onInvite: presentInvite)
        case .schedule:
            VStack(alignment: .leading, spacing: Layout.noticeSpacing) {
                if isConfirmed {
                    AppInlineNotice(
                        text: String(localized: "확정된 일정이에요. 수정하려면 확정을 취소해주세요", bundle: .module),
                        icon: .lock
                    )
                }
                TripScheduleList(
                    days: state.scheduleDays,
                    selectedDayID: $selectedDayID,
                    isEditable: !isConfirmed && state.isPlanner,
                    onAddPlace: { day in
                        let count = state.candidates.count
                        let route = TripRoute.pickCandidates(tripID: state.id, day: day.id, candidateCount: count)
                        router.present(route, style: .popup)
                    },
                    reorder: scheduleReorder
                )
            }
        }
    }

    private var isConfirmed: Bool {
        state.status == .confirmed
    }

    @ViewBuilder
    private var cta: some View {
        if isConfirmed {
            confirmedCTA
        } else {
            collectingCTA
        }
    }

    /// 확정된 여행은 일정 탭에서만 공유·확정 취소를 세로로 보인다(디자인 최종 5.7). 후보는 더 추가할 수 없다.
    /// 확정 취소는 계획자만 할 수 있어 동행자에게는 공유만 보인다(결정 S4).
    @ViewBuilder
    private var confirmedCTA: some View {
        if tab == .schedule {
            VStack(spacing: theme.metrics.spacing.sm) {
                Button(String(localized: "일정 공유하기", bundle: .module)) {
                    router.present(TripRoute.shareSchedule(id: state.id), style: .popup)
                }
                .buttonStyle(.appPrimary(size: .large))
                if state.isPlanner {
                    Button(String(localized: "확정 취소", bundle: .module)) {
                        router.present(TripRoute.cancelConfirmation(id: state.id), style: .popup)
                    }
                    .buttonStyle(.appSecondary(size: .large))
                }
            }
            .padding(.horizontal, Layout.ctaHorizontalPadding)
            .padding(.top, Layout.ctaTopPadding)
            .padding(.bottom, Layout.ctaBottomPadding)
            .background(theme.colors.background)
        }
    }

    /// 일정 확정은 계획자만 할 수 있어 동행자의 일정 탭에는 CTA 가 없다(결정 S4).
    /// 일정이 모두 비었으면 확정 버튼을 끄고 그 위에 이유를 적는다(디자인 최종 5.2).
    @ViewBuilder
    private var collectingCTA: some View {
        let title: String? = switch tab {
        case .candidates: String(localized: "여행지 추가하기", bundle: .module)
        case .schedule: state.isPlanner ? String(localized: "일정 확정하기", bundle: .module) : nil
        case .reactions: nil
        }
        if let title {
            let isScheduleEmpty = tab == .schedule && TripScheduleHint.isScheduleEmpty(state.scheduleDays)
            VStack(spacing: Layout.ctaHintSpacing) {
                if isScheduleEmpty {
                    Text(TripScheduleHint.confirmRequirement)
                        .appText(\.caption, color: \.textSecondary)
                }
                Button(title, action: ctaAction)
                    .buttonStyle(.appPrimary(size: .large))
                    .disabled(isScheduleEmpty)
            }
            .padding(.horizontal, Layout.ctaHorizontalPadding)
            .padding(.top, Layout.ctaTopPadding)
            .padding(.bottom, Layout.ctaBottomPadding)
            .background(theme.colors.background)
        }
    }

    private func presentInvite() {
        // 친구 초대 팝업(33_7.6).
        router.present(TripRoute.invite(id: state.id, isNewlyCreated: false), style: .popup)
    }

    private func ctaAction() {
        switch tab {
        case .candidates:
            router.present(TripRoute.addCandidate(tripID: state.id), style: .popup)
        case .schedule:
            router.present(TripConfirmEligibility.route(for: state), style: .popup)
        case .reactions:
            break
        }
    }

    private enum Layout {
        static let horizontalPadding: CGFloat = 20
        static let headerTopPadding: CGFloat = 8
        static let tabsTopPadding: CGFloat = 20
        static let contentTopPadding: CGFloat = 18
        static let bottomPadding: CGFloat = 16
        static let ctaHorizontalPadding: CGFloat = 20
        static let ctaTopPadding: CGFloat = 8
        /// 안전 영역 위 여백. 디자인 최종보다 조금 넉넉하게 둔다.
        static let ctaBottomPadding: CGFloat = 16
        static let noticeSpacing: CGFloat = 16
        /// 시안 5.2: 확정 안내와 버튼 사이.
        static let ctaHintSpacing: CGFloat = 12
    }
}

#Preview {
    NavigationStack {
        TripDetailContent(
            state: .sample,
            router: Router(),
            menuItems: [.edit, .delete],
            isMenuDisabled: false,
            reactingCandidateIDs: [],
            reactionRollbackCount: 0,
            onSelectMenuItem: { _ in },
            onReact: { _, _ in },
            scheduleReorder: TripScheduleList.ReorderActions(),
            refresh: {}
        )
    }
    .theme(.standard)
}
