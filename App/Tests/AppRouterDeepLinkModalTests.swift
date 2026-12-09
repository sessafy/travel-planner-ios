//
//  AppRouterDeepLinkModalTests.swift
//  TravelPlannerTests
//

import Domain
import Foundation
import Testing
@testable import TravelPlanner
import TripInterface

/// 모달을 띄우는 딥링크(초대 링크). 탭 스택 링크는 `AppRouterTests` 가 다룬다.
@MainActor
@Suite("AppRouter 모달 딥링크")
struct AppRouterDeepLinkModalTests {
    private let invitationRoute = AppRoute.trip(.invitation(code: "K7Q2MX"))

    @Test("준비된 라우터에 초대 링크를 넣으면 전체 화면 모달로 뜬다")
    func handle_invitationWhenReady_presentsFullScreenCover() throws {
        let router = Self.readyRouter()

        try router.handle(Self.invitationURL())

        #expect(router.presented?.root == invitationRoute)
        #expect(router.presented?.style == .fullScreenCover)
    }

    @Test("초대 링크는 홈 탭 루트로 돌아간 뒤 모달을 띄운다")
    func handle_invitation_resetsHomeStack() throws {
        let router = Self.readyRouter()
        router.selectedTab = .my
        router[path: .home] = [.trip(.detail(id: TripID(1)))]

        try router.handle(Self.invitationURL())

        #expect(router.selectedTab == .home)
        #expect(router[path: .home].isEmpty)
    }

    @Test("다른 모달이 떠 있어도 초대 모달로 바뀐다")
    func handle_invitationWithPresented_replacesModal() throws {
        let router = Self.readyRouter()
        router.presented = PresentedRoute(root: .trip(.addCandidate(tripID: TripID(1))), style: .sheet)

        try router.handle(Self.invitationURL())

        #expect(router.presented?.root == invitationRoute)
    }

    @Test("준비 전에 온 초대 링크는 markReady 뒤 모달로 뜬다")
    func handle_invitationBeforeReady_presentsOnMarkReady() throws {
        let router = AppRouter(gate: AllowAllDeepLinkGate())
        try router.handle(Self.invitationURL())
        #expect(router.presented == nil)

        router.markReady()

        #expect(router.presented?.root == invitationRoute)
    }

    /// 로그인 전 링크는 `completeSignIn()` 이 모달을 비운 뒤, 탭이 나타나며 불리는 `markReady()` 에서 열린다.
    @Test("로그인 전에 온 초대 링크는 로그인 뒤에도 남아 뜬다")
    func handle_invitationBeforeSignIn_staysAfterSignIn() throws {
        let router = AppRouter(gate: AllowAllDeepLinkGate(), initialPhase: .signedOut)
        try router.handle(Self.invitationURL())

        router.completeSignIn()
        router.markReady()

        #expect(router.presented?.root == invitationRoute)
    }

    @Test("모달 없는 링크는 떠 있던 모달을 닫는다")
    func handle_linkWithoutModal_clearsPresented() throws {
        let router = Self.readyRouter()
        router.presented = PresentedRoute(root: invitationRoute, style: .fullScreenCover)

        try router.handle(#require(URL(string: "travelplanner://home/trips/1")))

        #expect(router.presented == nil)
    }

    private static func readyRouter() -> AppRouter {
        let router = AppRouter(gate: AllowAllDeepLinkGate(), initialPhase: .signedIn)
        router.markReady()
        return router
    }

    private static func invitationURL() throws -> URL {
        try #require(URL(string: "travelplanner://invite/K7Q2MX"))
    }
}
