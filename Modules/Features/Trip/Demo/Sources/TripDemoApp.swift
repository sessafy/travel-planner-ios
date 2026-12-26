//
//  TripDemoApp.swift
//  TripDemo
//
//  Trip 화면만 띄우는 데모 앱. 첫 화면에서 여행 만들기와 여행 상세, 초대 링크 진입으로 간다.
//  앱의 RootView 가 하는 일(스택 생성, Route → 화면 매핑, 라우터 모달 표시)을 Trip 범위에서만 흉내 낸다.
//  서버와 잇는 화면(상세·후보·일정)은 스텁 저장소(`StubTripRepository`, `StubCandidateRepository`,
//  `StubScheduleRepository`)를 쓴다. 상세는 식별자와 상관없이 픽스처를 보여 준다.
//

import DesignSystem
import Domain
import DomainTesting
import Navigation
import SwiftUI
import Trip
import TripInterface

@main
struct TripDemoApp: App {
    init() {
        do {
            try FontRegistrar.registerBundledFonts()
        } catch {
            // 데모는 시스템 폰트로라도 화면을 보여 준다. 개발 중에는 바로 드러낸다.
            assertionFailure("번들 폰트를 등록하지 못했습니다: \(error)")
        }
    }

    @State private var router = Router()
    private let tripRepository = StubTripRepository()
    private let candidateRepository = StubCandidateRepository()
    private let scheduleRepository = StubScheduleRepository()

    var body: some Scene {
        WindowGroup {
            NavigationStack(path: $router.path) {
                List {
                    Button("여행 만들기") { router.push(TripRoute.create) }
                    // 만들기 폼을 거치지 않고 생성 완료 화면(08_2.4)을 바로 본다.
                    Button("여행 만든 직후") {
                        router.push(TripRoute.invite(id: TripDetailViewState.soloSampleID, isNewlyCreated: true))
                    }
                    Button("여행 상세") { router.push(TripRoute.detail(id: TripDetailViewState.sample.id)) }
                    Button("확정된 여행 상세") {
                        router.push(TripRoute.detail(id: TripDetailViewState.confirmedSampleID))
                    }
                    Button("1인 여행 상세") {
                        router.push(TripRoute.detail(id: TripDetailViewState.soloSampleID))
                    }
                    Section("초대 링크로 진입(동행자)") {
                        ForEach(DemoInvitation.allCases, id: \.self) { invitation in
                            Button(invitation.title) {
                                router.present(TripRoute.invitation(code: invitation.code), style: .fullScreenCover)
                            }
                        }
                    }
                }
                .navigationTitle("Trip Demo")
                .navigationDestination(for: TripRoute.self) { route in
                    screen(for: route)
                }
            }
            .sheet(item: modal(.sheet)) { modal in
                NavigationStack { screen(for: modal.route) }
                    .appPopupHost()
            }
            .fullScreenCover(item: modal(.fullScreenCover)) { modal in
                DemoModalStack(route: modal.route, parent: router, screen: screen(for:router:))
            }
            // 가운데 팝업은 앱의 RootView 처럼 화면 위에 덮는다.
            .appPopup(item: modal(.popup)) { modal in
                screen(for: modal.route)
            }
            .appPopupHost()
            .theme(.standard)
        }
    }

    /// 앱의 `AppContainer+Trip` 과 같은 매핑. 시트는 루트 라우터를 그대로 쓴다.
    private func screen(for route: TripRoute) -> some View {
        screen(for: route, router: router)
    }

    /// 전체 화면 모달은 안에서 push 할 수 있게 모달 전용 라우터(`DemoModalRouter`)를 넘긴다.
    @ViewBuilder
    private func screen(for route: TripRoute, router: any Routing) -> some View {
        switch route {
        case .create:
            TripCreateView(viewModel: TripCreateViewModel(tripRepository: tripRepository, onCreated: { id in
                router.push(TripRoute.invite(id: id, isNewlyCreated: true))
            }))
        case let .detail(id):
            TripDetailView(viewModel: detailViewModel(id: id, onClosed: { router.pop() }), router: router)
        case let .edit(id):
            TripEditView(
                viewModel: TripEditViewModel(
                    id: id,
                    tripRepository: tripRepository,
                    scheduleRepository: scheduleRepository,
                    onSaved: { router.pop() }
                )
            )
        case let .invite(id, isNewlyCreated):
            TripInviteView(
                viewModel: inviteViewModel(id: id),
                isNewlyCreated: isNewlyCreated,
                router: router,
                sharer: UnavailableTripKakaoSharer()
            )
        case let .invitation(code):
            TripInvitationView(viewModel: invitationViewModel(code: code), router: router)
        case .deletedTripNotice:
            TripDeletedNoticePopup(router: router)
        case let .candidateReactions(tripID):
            TripCandidateReactionView(
                viewModel: reactionViewModel(tripID: tripID),
                router: router,
                onClose: { router.dismiss() }
            )
        case let .suggestPlace(tripID):
            TripPlaceSuggestView(viewModel: candidateFormViewModel(tripID: tripID, onAdded: { router.pop() }))
        case .addCandidate, .candidateMenu, .editCandidate, .deleteCandidate:
            candidateScreen(for: route, router: router)
        case .cancelConfirmation, .pickCandidates, .confirmSchedule, .confirmUnavailable, .confirmed, .shareSchedule,
             .removeScheduleItem:
            scheduleScreen(for: route, router: router)
        }
    }

    /// 후보 팝업. 앱의 `AppContainer.makeCandidateView(for:router:)` 와 같은 매핑이다.
    @ViewBuilder
    private func candidateScreen(for route: TripRoute, router: any Routing) -> some View {
        switch route {
        case let .addCandidate(tripID):
            TripCandidateAddPopup(
                viewModel: candidateFormViewModel(tripID: tripID, onAdded: { router.dismiss() }),
                onClose: { router.dismiss() }
            )
        case let .candidateMenu(tripID, candidateID, placeName):
            TripCandidateMenuPopup(
                tripID: tripID,
                candidateID: candidateID,
                placeName: placeName,
                router: router
            )
        case let .editCandidate(tripID, candidateID):
            TripCandidateEditPopup(
                viewModel: TripCandidateEditViewModel(
                    tripID: tripID,
                    candidateID: candidateID,
                    candidateRepository: candidateRepository,
                    onSaved: { router.dismiss() }
                ),
                router: router
            )
        case let .deleteCandidate(tripID, candidateID, placeName):
            TripCandidateDeletePopup(
                viewModel: candidateDeleteViewModel(tripID: tripID, candidateID: candidateID, onDeleted: {
                    router.dismiss()
                }),
                placeName: placeName,
                router: router
            )
        case .create, .detail, .edit, .invite, .invitation, .deletedTripNotice, .candidateReactions, .suggestPlace,
             .cancelConfirmation, .pickCandidates, .confirmSchedule, .confirmUnavailable, .confirmed, .shareSchedule,
             .removeScheduleItem:
            // `screen(for:router:)` 가 직접 그리거나 일정 쪽으로 넘긴다. 여기로 오지 않는다.
            EmptyView()
        }
    }

    /// 일정·확정 화면. 앱의 `AppContainer.makeScheduleView(for:router:)` 와 같은 매핑이다.
    @ViewBuilder
    private func scheduleScreen(for route: TripRoute, router: any Routing) -> some View {
        switch route {
        case let .cancelConfirmation(id):
            TripCancelConfirmationPopup(
                viewModel: TripCancelConfirmationViewModel(
                    tripID: id,
                    scheduleRepository: scheduleRepository,
                    onCancelled: { router.dismiss() }
                ),
                router: router
            )
        case let .pickCandidates(tripID, day, candidateCount):
            TripCandidatePickerPopup(
                viewModel: TripCandidatePickerViewModel(
                    tripID: tripID,
                    day: day,
                    candidateRepository: candidateRepository,
                    scheduleRepository: scheduleRepository,
                    onAdded: { router.dismiss() }
                ),
                expectedCount: candidateCount,
                router: router
            )
        case let .removeScheduleItem(tripID, itemID, placeName):
            TripScheduleItemRemovePopup(
                viewModel: TripScheduleItemRemoveViewModel(
                    tripID: tripID,
                    itemID: itemID,
                    scheduleRepository: scheduleRepository,
                    onRemoved: { router.dismiss() }
                ),
                placeName: placeName,
                router: router
            )
        case let .confirmSchedule(id, dayCount, hasUnresponded):
            confirmPopup(id: id, dayCount: dayCount, hasUnresponded: hasUnresponded, router: router)
        case let .confirmUnavailable(id):
            TripConfirmUnavailablePopup(tripID: id, router: router)
        case let .confirmed(id):
            TripConfirmedView(viewModel: confirmedViewModel(id: id), router: router, sharer: UnavailableTripKakaoSharer())
        case let .shareSchedule(id):
            TripScheduleSharePopup(
                viewModel: confirmedViewModel(id: id),
                router: router,
                sharer: UnavailableTripKakaoSharer()
            )
        case .create, .detail, .edit, .invite, .invitation, .deletedTripNotice, .candidateReactions, .suggestPlace,
             .addCandidate, .candidateMenu, .editCandidate, .deleteCandidate:
            // `screen(for:router:)` 가 직접 그린다. 여기로 오지 않는다.
            EmptyView()
        }
    }

    private func confirmPopup(id: TripID, dayCount: Int, hasUnresponded: Bool, router: any Routing) -> some View {
        TripConfirmPopup(
            viewModel: confirmViewModel(id: id, router: router),
            expectedDayCount: dayCount,
            expectsUnresponded: hasUnresponded,
            router: router
        )
    }

    private func detailViewModel(id: TripID, onClosed: @escaping () -> Void) -> TripDetailViewModel {
        TripDetailViewModel(
            id: id,
            tripRepository: tripRepository,
            candidateRepository: candidateRepository,
            scheduleRepository: scheduleRepository,
            onClosed: onClosed
        )
    }

    private func reactionViewModel(tripID: TripID) -> TripCandidateReactionViewModel {
        TripCandidateReactionViewModel(
            tripID: tripID,
            tripRepository: tripRepository,
            candidateRepository: candidateRepository
        )
    }

    /// 계획자의 후보 추가 팝업과 동행자의 장소 제안이 함께 쓴다.
    private func candidateFormViewModel(tripID: TripID, onAdded: @escaping () -> Void) -> TripCandidateFormViewModel {
        TripCandidateFormViewModel(tripID: tripID, candidateRepository: candidateRepository, onAdded: onAdded)
    }

    private func candidateDeleteViewModel(
        tripID: TripID,
        candidateID: PlaceCandidateID,
        onDeleted: @escaping () -> Void
    ) -> TripCandidateDeleteViewModel {
        TripCandidateDeleteViewModel(
            tripID: tripID,
            candidateID: candidateID,
            candidateRepository: candidateRepository,
            onDeleted: onDeleted
        )
    }

    private func confirmedViewModel(id: TripID) -> TripConfirmedViewModel {
        TripConfirmedViewModel(
            tripID: id,
            tripRepository: tripRepository,
            scheduleRepository: scheduleRepository,
            inviteLinkScheme: DemoValue.inviteLinkScheme
        )
    }

    private func confirmViewModel(id: TripID, router: any Routing) -> TripConfirmViewModel {
        TripConfirmViewModel(
            tripID: id,
            scheduleRepository: scheduleRepository,
            candidateRepository: candidateRepository,
            onConfirmed: {
                router.dismiss()
                router.push(TripRoute.confirmed(id: id))
            }
        )
    }

    private func inviteViewModel(id: TripID) -> TripInviteViewModel {
        TripInviteViewModel(id: id, tripRepository: tripRepository, inviteLinkScheme: DemoValue.inviteLinkScheme)
    }

    /// 초대 코드마다 결과가 다른 스텁 저장소를 쓴다(`DemoInvitation`).
    private func invitationViewModel(code: String) -> TripInvitationViewModel {
        TripInvitationViewModel(
            code: code,
            invitationRepository: DemoInvitation(code: code).repository,
            // 아직 참여하지 않은 여행이라 읽을 수 없다. 읽히면 참여 화면 없이 상세로 간다.
            tripRepository: StubTripRepository(fetchTripResult: .failure(.notFound)),
            scheduleRepository: scheduleRepository
        )
    }

    /// `Router.presented` 를 해당 표시 방식의 `item` 바인딩으로 바꾼다. 닫히면 라우터에 알린다.
    private func modal(_ style: PresentationStyle) -> Binding<DemoModal?> {
        Binding {
            guard let presented = router.presented, presented.style == style,
                  let route = presented.route.base as? TripRoute
            else { return nil }
            return DemoModal(route: route)
        } set: { newValue in
            if newValue == nil, router.presented?.style == style {
                router.dismiss()
            }
        }
    }
}

/// 라우터가 띄운 모달 하나. Route 가 같으면 같은 모달로 본다.
private struct DemoModal: Identifiable {
    let route: TripRoute

    var id: TripRoute {
        route
    }
}

/// 데모 첫 화면에서 여는 초대 코드. 코드마다 스텁 저장소의 결과가 달라 다른 화면이 뜬다.
private enum DemoInvitation: CaseIterable {
    case open
    case confirmed
    case full
    case deleted
    case offline
    case invalid

    var title: String {
        switch self {
        case .open: "참여 가능(7.1)"
        case .confirmed: "확정된 여행(7.5)"
        case .full: "인원 초과(9.x)"
        case .deleted: "삭제된 여행(9.x)"
        case .offline: "네트워크 오류(9.x)"
        case .invalid: "유효하지 않은 링크(9.x)"
        }
    }

    /// 코드로 데모 초대를 고른다. 모르는 코드는 유효하지 않은 링크다.
    init(code: String) {
        self = Self.allCases.first { $0.code == code } ?? .invalid
    }

    var code: String {
        switch self {
        case .open: DemoValue.openCode
        case .confirmed: DemoValue.confirmedCode
        case .full: DemoValue.fullCode
        case .deleted: DemoValue.deletedCode
        case .offline: DemoValue.offlineCode
        case .invalid: DemoValue.invalidCode
        }
    }

    /// 인원 초과는 참여할 때, 나머지 실패는 조회할 때 난다.
    var repository: StubInvitationRepository {
        switch self {
        case .open:
            StubInvitationRepository()
        case .confirmed:
            StubInvitationRepository(
                previewResult: .success(.fixture(phase: .confirmed)),
                joinResult: .success(.fixture(phase: .confirmed, myRole: .companion))
            )
        case .full:
            StubInvitationRepository(joinResult: .failure(.tripFull))
        case .deleted:
            StubInvitationRepository(previewResult: .failure(.tripDeleted))
        case .offline:
            StubInvitationRepository(previewResult: .failure(.unavailable))
        case .invalid:
            StubInvitationRepository(previewResult: .failure(.notFound))
        }
    }
}

private enum DemoValue {
    static let openCode = "K7Q2MX"
    static let confirmedCode = "D0NE27"
    static let fullCode = "FULL44"
    static let deletedCode = "GONE00"
    static let offlineCode = "N0NET5"
    static let invalidCode = "NOPE00"
    /// 앱의 커스텀 스킴(`AppConstants.urlScheme`)과 같은 값. 데모는 Info.plist 로 받지 않는다.
    static let inviteLinkScheme = "travelplanner"
}

/// 전체 화면 모달 안의 스택. 앱의 `RootView` 가 모달마다 라우터를 따로 두는 것을 흉내 낸다.
private struct DemoModalStack<Screen: View>: View {
    init(route: TripRoute, parent: Router, screen: @escaping (TripRoute, any Routing) -> Screen) {
        self.route = route
        self.screen = screen
        _router = State(initialValue: DemoModalRouter(parent: parent))
    }

    private let route: TripRoute
    private let screen: (TripRoute, any Routing) -> Screen
    @State private var router: DemoModalRouter

    var body: some View {
        NavigationStack(path: $router.path) {
            screen(route, router)
                .navigationDestination(for: TripRoute.self) { route in
                    screen(route, router)
                }
        }
        .appPopupHost()
    }
}

/// 모달 안에서 쓰는 라우터. push 는 모달 스택에 쌓고, 모달 표시·닫기는 루트 라우터에 맡긴다.
@Observable
private final class DemoModalRouter: Routing {
    init(parent: Router) {
        self.parent = parent
    }

    var path = NavigationPath()
    private let parent: Router

    func push(_ route: some Route) {
        path.append(route)
    }

    func pop() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }

    func popToRoot() {
        path.removeLast(path.count)
    }

    func present(_ route: some Route, style: PresentationStyle) {
        parent.present(route, style: style)
    }

    func dismiss() {
        parent.dismiss()
    }

    func dismiss(thenPush route: some Route) {
        parent.dismiss(thenPush: route)
    }
}
