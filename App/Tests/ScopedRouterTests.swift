//
//  ScopedRouterTests.swift
//  TravelPlannerTests
//

import Domain
import LoginInterface
import Navigation
import Testing
@testable import TravelPlanner
import TripInterface

@MainActor
@Suite("ScopedRouter")
struct ScopedRouterTests {
    /// 탭 문맥은 로그인한 동안만 유효하므로 로그인한 상태에서 시작한다.
    private let appRouter = AppRouter(gate: AllowAllDeepLinkGate(), initialPhase: .signedIn)

    @Test("탭 문맥에서 push 하면 그 탭의 스택에 쌓인다")
    func push_tabScope_appendsToTabPath() {
        appRouter.router(for: .home).push(TripRoute.detail(id: TripID(1)))

        #expect(appRouter[path: .home] == [.trip(.detail(id: TripID(1)))])
    }

    @Test("탭 문맥에서 push 해도 모달 스택은 그대로다")
    func push_tabScope_keepsPresentedPath() {
        let modal = presentModal()

        appRouter.router(for: .home).push(TripRoute.detail(id: TripID(1)))

        #expect(appRouter[presentedPath: modal.id].isEmpty)
    }

    @Test("루트에서 pop 해도 아무 일도 일어나지 않는다")
    func pop_atRoot_keepsPathEmpty() {
        appRouter.router(for: .home).pop()

        #expect(appRouter[path: .home].isEmpty)
    }

    @Test("pop 하면 한 단계 돌아간다")
    func pop_afterPushes_removesLast() {
        let router = appRouter.router(for: .home)
        router.push(TripRoute.detail(id: TripID(1)))
        router.push(TripRoute.detail(id: TripID(2)))

        router.pop()

        #expect(appRouter[path: .home] == [.trip(.detail(id: TripID(1)))])
    }

    @Test("popToRoot 는 쌓인 경로를 모두 비운다")
    func popToRoot_afterPushes_emptiesPath() {
        let router = appRouter.router(for: .home)
        router.push(TripRoute.detail(id: TripID(1)))
        router.push(TripRoute.detail(id: TripID(2)))

        router.popToRoot()

        #expect(appRouter[path: .home].isEmpty)
    }

    @Test("모달 문맥에서 push 하면 모달 스택에 쌓인다")
    func push_presentedScope_appendsToPresentedPath() {
        let modal = presentModal()

        appRouter.router(forPresented: modal.id).push(TripRoute.detail(id: TripID(1)))

        #expect(appRouter[presentedPath: modal.id] == [.trip(.detail(id: TripID(1)))])
    }

    @Test("모달 문맥에서 push 해도 탭 스택은 그대로다")
    func push_presentedScope_keepsTabPath() {
        let modal = presentModal()

        appRouter.router(forPresented: modal.id).push(TripRoute.detail(id: TripID(1)))

        #expect(appRouter[path: .home].isEmpty)
    }

    @Test("팝업 문맥에서 push 하면 팝업을 닫는다")
    func push_popupScope_dismissesPopup() {
        let popup = presentModal(style: .popup)

        appRouter.router(forPresented: popup.id).push(TripRoute.confirmed(id: TripID(1)))

        #expect(appRouter.presented == nil)
    }

    @Test("팝업 문맥에서 push 하면 지금 탭의 스택에 쌓인다")
    func push_popupScope_appendsToSelectedTabPath() {
        appRouter.selectedTab = .my
        let popup = presentModal(style: .popup)

        appRouter.router(forPresented: popup.id).push(TripRoute.confirmed(id: TripID(1)))

        #expect(appRouter[path: .my] == [.trip(.confirmed(id: TripID(1)))])
    }

    @Test("모달을 닫고 이동하면 아래 탭 스택에 쌓인다", arguments: [PresentationStyle.fullScreenCover, .sheet, .popup])
    func dismissThenPush_presentedScope_closesModalAndPushesBeneath(style: PresentationStyle) {
        let modal = presentModal(style: style)

        appRouter.router(forPresented: modal.id).dismiss(thenPush: TripRoute.detail(id: TripID(1)))

        #expect(appRouter.presented == nil)
        #expect(appRouter[path: .home] == [.trip(.detail(id: TripID(1)))])
    }

    @Test("탭 문맥에서 닫고 이동하면 그 탭에 push 한다")
    func dismissThenPush_tabScope_pushes() {
        appRouter.router(for: .my).dismiss(thenPush: TripRoute.detail(id: TripID(1)))

        #expect(appRouter[path: .my] == [.trip(.detail(id: TripID(1)))])
    }

    @Test("닫힌 모달의 라우터로 늦게 닫고 이동해도 무시한다")
    func dismissThenPush_closedModalRouter_isIgnored() {
        let modal = presentModal()
        let lateRouter = appRouter.router(forPresented: modal.id)
        appRouter.presented = nil

        lateRouter.dismiss(thenPush: TripRoute.detail(id: TripID(1)))

        #expect(appRouter[path: .home].isEmpty)
    }

    @Test("모달이 없을 때 모달 문맥에서 push 하면 무시한다")
    func push_presentedScopeWithoutModal_isIgnored() {
        let modal = presentModal()
        appRouter.presented = nil

        appRouter.router(forPresented: modal.id).push(TripRoute.detail(id: TripID(1)))

        #expect(appRouter[path: .home].isEmpty)
    }

    @Test("닫힌 모달의 라우터로 늦게 push 해도 다음 모달 스택은 그대로다")
    func push_closedModalRouter_keepsNextModalPath() {
        let first = presentModal(detailID: 1)
        let lateRouter = appRouter.router(forPresented: first.id)
        let second = presentModal(detailID: 2)

        lateRouter.push(TripRoute.detail(id: TripID(1)))

        #expect(appRouter[presentedPath: second.id].isEmpty)
    }

    @Test("닫힌 모달의 라우터로 늦게 dismiss 해도 다음 모달은 닫히지 않는다")
    func dismiss_closedModalRouter_keepsNextModal() throws {
        let first = presentModal(detailID: 1)
        let lateRouter = appRouter.router(forPresented: first.id)
        let second = presentModal(detailID: 2)

        lateRouter.dismiss()

        #expect(try #require(appRouter.presented).id == second.id)
    }

    @Test("닫힌 모달의 라우터로 늦게 present 해도 다음 모달을 교체하지 않는다")
    func present_closedModalRouter_keepsNextModal() throws {
        let first = presentModal(detailID: 1)
        let lateRouter = appRouter.router(forPresented: first.id)
        let second = presentModal(detailID: 2)

        lateRouter.present(TripRoute.detail(id: TripID(1)), style: .sheet)

        #expect(try #require(appRouter.presented).id == second.id)
    }

    @Test("present 하면 Route 와 방식으로 모달을 띄운다")
    func present_route_setsPresented() throws {
        appRouter.router(for: .home).present(TripRoute.detail(id: TripID(1)), style: .fullScreenCover)

        let presented = try #require(appRouter.presented)
        #expect(presented.root == .trip(.detail(id: TripID(1))))
        #expect(presented.style == .fullScreenCover)
    }

    @Test("이미 모달이 떠 있으면 교체한다")
    func present_whilePresented_replacesModal() throws {
        let router = appRouter.router(for: .home)
        router.present(TripRoute.detail(id: TripID(1)), style: .sheet)

        router.present(TripRoute.detail(id: TripID(2)), style: .sheet)

        let presented = try #require(appRouter.presented)
        #expect(presented.root == .trip(.detail(id: TripID(2))))
    }

    @Test("dismiss 하면 모달이 닫힌다")
    func dismiss_whilePresented_clearsPresented() {
        let modal = presentModal()

        appRouter.router(forPresented: modal.id).dismiss()

        #expect(appRouter.presented == nil)
    }

    @Test("같은 탭이면 같은 라우터 인스턴스를 돌려준다")
    func routerForTab_calledTwice_returnsSameInstance() {
        let first = appRouter.router(for: .home)
        let second = appRouter.router(for: .home)

        #expect(first === second)
    }

    @Test("떠 있는 모달의 라우터로 present 하면 다른 모달로 교체한다")
    func present_activeModalRouter_replacesModal() throws {
        let modal = presentModal(detailID: 1)

        appRouter.router(forPresented: modal.id).present(TripRoute.detail(id: TripID(2)), style: .fullScreenCover)

        #expect(try #require(appRouter.presented).style == .fullScreenCover)
    }

    @Test("같은 모달이면 같은 라우터 인스턴스를 돌려준다")
    func routerForPresented_sameModal_returnsSameInstance() {
        let modal = presentModal()

        let first = appRouter.router(forPresented: modal.id)
        let second = appRouter.router(forPresented: modal.id)

        #expect(first === second)
    }

    @Test("다른 모달이면 다른 라우터 인스턴스를 돌려준다")
    func routerForPresented_otherModal_returnsNewInstance() {
        let first = appRouter.router(forPresented: presentModal(detailID: 1).id)
        let second = appRouter.router(forPresented: presentModal(detailID: 2).id)

        #expect(first !== second)
    }

    // MARK: 로그인 흐름

    @Test("로그인 흐름 문맥에서 push 하면 로그인 흐름 스택에 쌓인다")
    func push_authScope_appendsToAuthPath() {
        let signedOutRouter = AppRouter(gate: AllowAllDeepLinkGate(), initialPhase: .signedOut)

        signedOutRouter.authRouter.push(LoginRoute.termsAgreement(.reagreement))

        #expect(signedOutRouter.authPath == [.login(.termsAgreement(.reagreement))])
    }

    @Test("로그인 뒤에는 로그인 흐름 문맥의 push 를 무시한다")
    func push_authScopeWhenSignedIn_isIgnored() {
        let signedInRouter = AppRouter(gate: AllowAllDeepLinkGate(), initialPhase: .signedIn)

        signedInRouter.authRouter.push(LoginRoute.termsAgreement(.reagreement))

        #expect(signedInRouter.authPath.isEmpty)
    }

    @Test("로그인 뒤에는 로그인 흐름 문맥의 present 를 무시한다")
    func present_authScopeWhenSignedIn_isIgnored() {
        let signedInRouter = AppRouter(gate: AllowAllDeepLinkGate(), initialPhase: .signedIn)

        signedInRouter.authRouter.present(LoginRoute.withdrawnAccount, style: .sheet)

        #expect(signedInRouter.presented == nil)
    }

    @Test("로그인 흐름 문맥에서 present 하면 모달이 뜬다")
    func present_authScope_setsPresented() {
        let signedOutRouter = AppRouter(gate: AllowAllDeepLinkGate(), initialPhase: .signedOut)

        signedOutRouter.authRouter.present(LoginRoute.withdrawnAccount, style: .sheet)

        #expect(signedOutRouter.presented?.root == .login(.withdrawnAccount))
    }

    @Test("로그인 흐름 문맥에서 push 해도 탭 스택은 그대로다")
    func push_authScope_keepsTabPath() {
        let signedOutRouter = AppRouter(gate: AllowAllDeepLinkGate(), initialPhase: .signedOut)

        signedOutRouter.authRouter.push(LoginRoute.termsAgreement(.reagreement))

        #expect(signedOutRouter[path: .home].isEmpty)
    }

    /// 로그인한 동안 받아 둔 탭 라우터가 로그아웃 뒤 늦게 push 하는 실제 순서를 따른다.
    @Test("로그아웃 뒤 늦게 온 탭 문맥의 push 를 무시한다")
    func push_tabScopeAfterSignOut_isIgnored() {
        let signedInRouter = AppRouter(gate: AllowAllDeepLinkGate(), initialPhase: .signedIn)
        let home = signedInRouter.router(for: .home)

        signedInRouter.signOut()
        home.push(TripRoute.detail(id: TripID(1)))

        #expect(signedInRouter[path: .home].isEmpty)
    }

    /// 라우터 소유 모달을 띄우고 돌려준다. 이미 떠 있으면 교체한다.
    ///
    /// 모달끼리는 `PresentedRoute.id`(매번 새 UUID)로 구분된다. `detailID` 는 루트 화면의 식별자일 뿐이다.
    @discardableResult
    private func presentModal(detailID: Int64 = 9, style: PresentationStyle = .sheet) -> PresentedRoute {
        let modal = PresentedRoute(root: .trip(.detail(id: TripID(detailID))), style: style)
        appRouter.presented = modal
        return modal
    }
}
