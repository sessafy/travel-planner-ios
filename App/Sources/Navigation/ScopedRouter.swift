//
//  ScopedRouter.swift
//  TravelPlanner
//

import Navigation

/// 탭 하나 또는 모달 하나의 문맥에서 `AppRouter` 를 조작하는 `Routing` 어댑터.
///
/// 뷰모델은 자기가 어느 탭·모달에 있는지 모른 채 `Routing` 만 본다.
/// `AppRouter` 가 문맥마다 하나씩 만들어 캐시하므로 직접 만들지 않는다.
@MainActor
final class ScopedRouter: Routing {
    enum Scope: Hashable {
        case tab(AppTab)
        /// 모달 하나. 그 모달이 떠 있는 동안만 요청을 반영한다.
        case presented(PresentedRoute.ID)
        /// 로그인 흐름(로그인 화면 위 스택). 로그인 전에만 요청을 반영한다.
        case auth
    }

    let scope: Scope
    /// `AppRouter` 가 이 어댑터를 소유하므로 순환을 피하려고 약하게 참조한다.
    private weak var appRouter: AppRouter?

    init(scope: Scope, appRouter: AppRouter) {
        self.scope = scope
        self.appRouter = appRouter
    }

    func push(_ route: some Route) {
        guard let appRoute = AppRoute(route) else {
            assertionFailure("\(type(of: route)) 가 AppRoute 에 없습니다. AppRoute.init?(_:) 에 분기를 추가하세요.")
            return
        }
        // 가운데 팝업은 자기 스택이 없다(`RootView.popup`). 팝업을 닫고 그 아래 스택에 쌓는다(예: 확정 → 확정 완료 화면).
        if case .presented = scope, let appRouter, isActive(in: appRouter), appRouter.presented?.style == .popup {
            replaceModal(with: appRoute, in: appRouter)
            return
        }
        updatePath { $0.append(appRoute) }
    }

    func pop() {
        // 루트에서 뒤로 가기는 할 일이 없다.
        updatePath { path in
            guard !path.isEmpty else { return }
            path.removeLast()
        }
    }

    func popToRoot() {
        updatePath { $0.removeAll() }
    }

    func present(_ route: some Route, style: PresentationStyle) {
        guard let appRoute = AppRoute(route) else {
            assertionFailure("\(type(of: route)) 가 AppRoute 에 없습니다. AppRoute.init?(_:) 에 분기를 추가하세요.")
            return
        }
        guard let appRouter, isActive(in: appRouter) else { return }
        appRouter.presented = PresentedRoute(root: appRoute, style: style)
    }

    func dismiss() {
        guard let appRouter, isActive(in: appRouter) else { return }
        appRouter.presented = nil
    }

    func dismiss(thenPush route: some Route) {
        guard case .presented = scope else {
            push(route)
            return
        }
        guard let appRoute = AppRoute(route) else {
            assertionFailure("\(type(of: route)) 가 AppRoute 에 없습니다. AppRoute.init?(_:) 에 분기를 추가하세요.")
            return
        }
        guard let appRouter, isActive(in: appRouter) else { return }
        replaceModal(with: appRoute, in: appRouter)
    }

    /// 떠 있는 모달을 닫고 그 아래 스택에 쌓는다.
    private func replaceModal(with route: AppRoute, in appRouter: AppRouter) {
        appRouter.presented = nil
        appRouter.pushBeneathModal(route)
    }

    private func updatePath(_ body: (inout [AppRoute]) -> Void) {
        guard let appRouter, isActive(in: appRouter) else { return }
        switch scope {
        case let .tab(tab):
            body(&appRouter[path: tab])
        case let .presented(id):
            body(&appRouter[presentedPath: id])
        case .auth:
            body(&appRouter.authPath)
        }
    }

    /// 탭 문맥은 로그인한 동안만 유효하다. 로그아웃 뒤 늦게 온 push 가 탭 스택에 쌓여 다음 로그인 때 이전 화면이 보이지 않게 한다.
    /// 모달 문맥은 자기 모달이 지금 떠 있을 때만 유효하다.
    /// 모달이 닫힌 뒤 늦게 온 요청(비동기 작업 뒤의 push·dismiss 등)이 다음 모달을 바꾸지 않게 한다.
    /// 로그인 흐름 문맥은 로그인 전에만 유효하다. 로그인 뒤 늦게 온 요청이 탭 위에 모달을 띄우지 않게 한다.
    private func isActive(in appRouter: AppRouter) -> Bool {
        switch scope {
        case .tab:
            appRouter.phase == .signedIn
        case let .presented(id):
            appRouter.presented?.id == id
        case .auth:
            appRouter.phase == .signedOut
        }
    }
}
