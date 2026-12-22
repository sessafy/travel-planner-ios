//
//  AppRouter.swift
//  TravelPlanner
//

import Foundation
import LoginInterface
import Navigation
import Observation
import TripInterface

/// 앱 전체의 화면 이동 상태. 시작 단계, 로그인 흐름 스택, 선택된 탭, 탭별 스택, 모달 한 단계를 소유한다.
///
/// 뷰는 이 상태를 바인딩만 하고, 뷰모델은 `router(for:)` 가 돌려주는 `Routing` 으로 요청한다.
/// 딥링크·푸시는 모두 `handle(_:)` 한 입구로 들어온다.
///
/// 루트 화면이 나타나기 전(`markReady()` 전)이나 게이트가 거부한 링크는 마지막 하나만 보류했다가
/// `markReady()` 또는 `resumePending()` 에서 연다. 로그아웃하면 다시 보류하는 상태로 돌아간다.
@MainActor
@Observable
final class AppRouter {
    private(set) var phase: LaunchPhase
    var selectedTab: AppTab = .home
    private(set) var paths: [AppTab: [AppRoute]] = [:]
    var presented: PresentedRoute?
    private var storedAuthPath: [AppRoute] = []

    @ObservationIgnored private var pending: DeepLink?
    @ObservationIgnored private var isReady = false
    @ObservationIgnored private let gate: any DeepLinkGate
    @ObservationIgnored private let parser = DeepLinkParser()
    @ObservationIgnored private var tabRouters: [AppTab: ScopedRouter] = [:]
    @ObservationIgnored private var presentedRouter: ScopedRouter?
    @ObservationIgnored private var authScopedRouter: ScopedRouter?

    /// - Parameter initialPhase: UI 테스트가 스플래시·약관을 건너뛸 때만 바꾼다(`AppDelegate`).
    init(gate: any DeepLinkGate, initialPhase: LaunchPhase = .splash) {
        self.gate = gate
        phase = initialPhase
    }

    /// 로그인 흐름(로그인 화면 위)의 스택. `NavigationStack(path: $router.authPath)` 로 바인딩한다.
    ///
    /// 로그인 전(`.signedOut`)에만 쓰기를 반영한다. 단계가 바뀌며 사라지는 스택이 빈 배열을 써도
    /// 다음 로그인 흐름의 상태를 건드리지 않게 한다(`presentedPath` 와 같은 기준).
    var authPath: [AppRoute] {
        get { storedAuthPath }
        set {
            guard phase == .signedOut else { return }
            storedAuthPath = newValue
        }
    }

    /// 탭의 스택. `NavigationStack(path: $router[path: tab])` 로 바인딩한다.
    subscript(path tab: AppTab) -> [AppRoute] {
        get { paths[tab] ?? [] }
        set { paths[tab] = newValue }
    }

    /// 모달 `id` 의 스택. `NavigationStack(path: $router[presentedPath: presented.id])` 로 바인딩한다.
    ///
    /// 그 모달이 지금 떠 있을 때만 읽고 쓴다. 다른 모달이면 비어 있고 쓰기는 무시된다.
    /// 닫히는 중인 모달의 스택이 다음 모달의 경로를 읽거나 덮어쓰지 않게 한다(D6 과 같은 기준).
    subscript(presentedPath id: PresentedRoute.ID) -> [AppRoute] {
        get { presented?.id == id ? presented?.path ?? [] : [] }
        set {
            guard presented?.id == id else { return }
            presented?.path = newValue
        }
    }

    /// 방식이 `style` 인 모달. `.sheet(item: $router[presented: .sheet])` 처럼 방식별로 바인딩한다.
    ///
    /// 시스템이 닫으며 `nil` 을 쓰면, 지금 떠 있는 모달이 그 방식일 때만 닫는다.
    /// 다른 방식으로 교체되는 중에 이전 표시가 닫히며 새 모달까지 지우는 일을 막는다.
    subscript(presented style: PresentationStyle) -> PresentedRoute? {
        get { presented?.style == style ? presented : nil }
        set {
            if let newValue {
                presented = newValue
            } else if presented?.style == style {
                presented = nil
            }
        }
    }

    // MARK: 탭 막대

    /// 탭을 바꾼다. 탭 막대를 누른 것과 같아 각 탭의 스택과 떠 있는 모달은 그대로 둔다.
    /// 피처는 탭을 모르므로 App 이 화면을 만들 때 클로저로 이어 준다(홈 프로필 버튼 → 마이).
    func selectTab(_ tab: AppTab) {
        selectedTab = tab
    }

    /// 탭 막대 가운데 버튼. 지금 탭의 스택에 여행 만들기를 push 한다.
    func startTripCreation() {
        router(for: selectedTab).push(TripRoute.create)
    }

    /// 모달 아래에 보이는 스택에 쌓는다. 탭이면 지금 탭, 로그인 흐름이면 로그인 스택이다.
    /// 자기 스택이 없는 팝업에서 화면을 이어 열 때(`ScopedRouter.push(_:)`)와 모달을 닫고 이동할 때
    /// (`ScopedRouter.dismiss(thenPush:)`) 쓴다.
    func pushBeneathModal(_ route: AppRoute) {
        switch phase {
        case .signedIn:
            self[path: selectedTab].append(route)
        case .signedOut:
            authPath.append(route)
        case .splash:
            // 스플래시에는 스택이 없다.
            break
        }
    }

    // MARK: 뷰모델용 Routing

    /// 로그인 흐름 문맥의 `Routing`. 로그인 전에만 요청을 반영한다.
    var authRouter: any Routing {
        if let authScopedRouter {
            return authScopedRouter
        }
        let router = ScopedRouter(scope: .auth, appRouter: self)
        authScopedRouter = router
        return router
    }

    /// 탭 문맥의 `Routing`. 같은 탭이면 같은 인스턴스를 돌려준다.
    func router(for tab: AppTab) -> any Routing {
        if let cached = tabRouters[tab] {
            return cached
        }
        let router = ScopedRouter(scope: .tab(tab), appRouter: self)
        tabRouters[tab] = router
        return router
    }

    /// 모달 하나(`id`)의 `Routing`. 같은 모달이면 같은 인스턴스를 돌려준다.
    ///
    /// 모달 안의 화면에는 `router(for:)` 가 아니라 이 값을 넘긴다(`RootView` 가 `makeView(for:router:session:)` 로 넘긴다).
    /// 탭 라우터를 넘기면 push 가 모달 뒤의 탭 스택에 쌓인다.
    ///
    /// 라우터는 그 모달에 묶여 있다. 모달이 닫힌 뒤 늦게 온 요청은 다음에 뜬 다른 모달에 적용되지 않는다.
    /// 모달은 한 번에 하나이므로 마지막 모달의 라우터만 캐시한다.
    func router(forPresented id: PresentedRoute.ID) -> any Routing {
        if let presentedRouter, presentedRouter.scope == .presented(id) {
            return presentedRouter
        }
        let router = ScopedRouter(scope: .presented(id), appRouter: self)
        presentedRouter = router
        return router
    }

    // MARK: 딥링크

    /// 모든 링크의 입구. 해석할 수 없는 URL 은 무시한다.
    func handle(_ url: URL) {
        guard let link = parser.parse(url) else { return }
        guard isReady, gate.canOpen(link) else {
            pending = link
            return
        }
        pending = nil
        apply(link)
    }

    /// 루트 화면이 나타났을 때 부른다. 보류된 링크가 있으면 연다.
    func markReady() {
        isReady = true
        resumePending()
    }

    /// 보류된 링크를 다시 시도한다. 로그인 등으로 게이트 조건이 바뀐 뒤 부른다.
    func resumePending() {
        guard isReady, let link = pending, gate.canOpen(link) else { return }
        pending = nil
        apply(link)
    }

    // MARK: 시작 단계

    var isReagreeingToTerms: Bool {
        phase == .signedOut && storedAuthPath.contains(.login(.termsAgreement(.reagreement)))
    }

    func finishSplash(isSignedIn: Bool) {
        guard phase == .splash else { return }
        phase = isSignedIn ? .signedIn : .signedOut
    }

    func completeSignIn() {
        storedAuthPath = []
        presented = nil
        phase = .signedIn
    }

    /// 탭 상태를 남기면 다음 로그인 때 이전 스택이 보이므로 모두 비운다.
    /// 로그인 전에 온 링크는 다시 보류해야 하므로 준비 상태도 되돌린다. 탭이 다시 보이면 `markReady()` 가 불린다.
    func signOut() {
        leaveTabs(authPath: [])
    }

    /// 로그인 때 재동의와 같은 화면(로그인 화면 위 push)을 쓴다. 탭 단계를 떠나므로 시트를 가진 탭 화면도 함께 빠지고,
    /// 재동의 중 온 링크는 로그인 전처럼 보류된다. 동의 후 탭이 새로 만들어져 실패 상태로 남은 화면이 없다.
    func requireTermsReagreement() {
        guard phase == .signedIn else { return }
        leaveTabs(authPath: [.login(.termsAgreement(.reagreement))])
    }

    /// 탭 단계를 떠나 로그인 흐름으로 간다. 모달·탭 스택·선택 탭·준비 상태를 처음으로 되돌린다.
    private func leaveTabs(authPath: [AppRoute]) {
        presented = nil
        paths = [:]
        selectedTab = .home
        storedAuthPath = authPath
        isReady = false
        phase = .signedOut
    }

    /// 떠 있던 모달을 닫고 탭·스택을 바꾼 뒤, 링크에 모달이 있으면 그 위에 띄운다.
    private func apply(_ link: DeepLink) {
        presented = nil
        selectedTab = link.tab
        paths[link.tab] = link.path
        if let modal = link.modal {
            presented = PresentedRoute(root: modal.route, style: modal.style)
        }
    }
}

extension AppRouter: SessionControlling {}
