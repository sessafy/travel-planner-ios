//
//  AppRouterSessionTests.swift
//  TravelPlannerTests
//

import Domain
import Foundation
import Testing
@testable import TravelPlanner
import TripInterface

/// 시작 단계(스플래시 → 로그인 흐름 → 탭)와 로그아웃. `SessionControlling` 의 분기를 고정한다.
@MainActor
@Suite("AppRouter 시작 단계")
struct AppRouterSessionTests {
    private let detailPath: [AppRoute] = [.trip(.detail(id: TripID(1)))]

    @Test("기본 시작 단계는 스플래시다")
    func init_default_phaseIsSplash() {
        let router = AppRouter(gate: AllowAllDeepLinkGate())

        #expect(router.phase == .splash)
    }

    @Test("저장된 세션 없이 스플래시를 마치면 로그인 전 단계가 된다")
    func finishSplash_notSignedIn_becomesSignedOut() {
        let router = AppRouter(gate: AllowAllDeepLinkGate())

        router.finishSplash(isSignedIn: false)

        #expect(router.phase == .signedOut)
    }

    @Test("저장된 세션이 있으면 스플래시를 마치고 탭 단계가 된다")
    func finishSplash_signedIn_becomesSignedIn() {
        let router = AppRouter(gate: AllowAllDeepLinkGate())

        router.finishSplash(isSignedIn: true)

        #expect(router.phase == .signedIn)
    }

    /// 스플래시 타이머가 늦게 끝나도 이미 로그인한 사용자를 로그인 화면으로 돌려보내지 않는다.
    @Test("로그인 뒤에 스플래시를 마쳐도 단계는 그대로다")
    func finishSplash_whenSignedIn_keepsSignedIn() {
        let router = AppRouter(gate: AllowAllDeepLinkGate(), initialPhase: .signedIn)

        router.finishSplash(isSignedIn: false)

        #expect(router.phase == .signedIn)
    }

    @Test("로그인을 마치면 탭 단계가 된다")
    func completeSignIn_fromSignedOut_becomesSignedIn() {
        let router = AppRouter(gate: AllowAllDeepLinkGate(), initialPhase: .signedOut)

        router.completeSignIn()

        #expect(router.phase == .signedIn)
    }

    @Test("로그인을 마치면 로그인 흐름 스택을 비운다")
    func completeSignIn_withAuthPath_clearsAuthPath() {
        let router = AppRouter(gate: AllowAllDeepLinkGate(), initialPhase: .signedOut)
        router.authPath = [.login(.termsAgreement(.reagreement))]

        router.completeSignIn()

        #expect(router.authPath.isEmpty)
    }

    @Test("로그인을 마치면 로그인 화면 위 모달을 닫는다")
    func completeSignIn_withPresented_clearsPresented() {
        let router = AppRouter(gate: AllowAllDeepLinkGate(), initialPhase: .signedOut)
        router.presented = PresentedRoute(root: .login(.withdrawnAccount), style: .sheet)

        router.completeSignIn()

        #expect(router.presented == nil)
    }

    @Test("로그아웃하면 로그인 전 단계가 된다")
    func signOut_whenSignedIn_becomesSignedOut() {
        let router = Self.readyRouter(phase: .signedIn)

        router.signOut()

        #expect(router.phase == .signedOut)
    }

    @Test("로그아웃하면 탭 스택을 비운다")
    func signOut_withTabPaths_clearsPaths() {
        let router = Self.readyRouter(phase: .signedIn)
        router[path: .home] = detailPath
        router[path: .my] = detailPath

        router.signOut()

        #expect(router.paths.isEmpty)
    }

    @Test("로그아웃하면 모달을 닫는다")
    func signOut_withPresented_clearsPresented() {
        let router = Self.readyRouter(phase: .signedIn)
        router.presented = PresentedRoute(root: .trip(.detail(id: TripID(9))), style: .sheet)

        router.signOut()

        #expect(router.presented == nil)
    }

    @Test("로그아웃하면 홈 탭으로 돌아간다")
    func signOut_onMyTab_selectsHome() {
        let router = Self.readyRouter(phase: .signedIn)
        router.selectedTab = .my

        router.signOut()

        #expect(router.selectedTab == .home)
    }

    @Test("로그아웃 뒤에 온 링크는 markReady 전까지 보류한다")
    func handle_afterSignOut_keepsStateUntilReady() throws {
        let router = Self.readyRouter(phase: .signedIn)
        router.signOut()

        try router.handle(Self.url("travelplanner://home/trips/1"))

        #expect(router[path: .home].isEmpty)
    }

    @Test("로그아웃 뒤 보류한 링크는 다시 탭이 보이면 적용된다")
    func markReady_afterSignOutAndSignIn_appliesPendingLink() throws {
        let router = Self.readyRouter(phase: .signedIn)
        router.signOut()
        try router.handle(Self.url("travelplanner://home/trips/1"))
        router.completeSignIn()

        router.markReady()

        #expect(router[path: .home] == detailPath)
    }

    // MARK: - 약관 재동의

    @Test("탭에서 재동의가 필요하면 로그인 흐름의 재동의 화면으로 간다")
    func requireTermsReagreement_whenSignedIn_showsReagreementOverLogin() {
        let router = Self.readyRouter(phase: .signedIn)

        router.requireTermsReagreement()

        #expect(router.phase == .signedOut)
        #expect(router.authPath == [.login(.termsAgreement(.reagreement))])
    }

    @Test("재동의로 가면 탭 스택·모달·선택 탭을 처음으로 되돌린다")
    func requireTermsReagreement_withTabState_clearsTabState() {
        let router = Self.readyRouter(phase: .signedIn)
        router.selectedTab = .my
        router[path: .my] = detailPath
        router.presented = PresentedRoute(root: .trip(.detail(id: TripID(9))), style: .sheet)

        router.requireTermsReagreement()

        #expect(router.paths.isEmpty)
        #expect(router.presented == nil)
        #expect(router.selectedTab == .home)
    }

    @Test("탭 단계가 아니면 재동의 요청을 무시한다", arguments: [LaunchPhase.splash, .signedOut])
    func requireTermsReagreement_whenNotSignedIn_isIgnored(phase: LaunchPhase) {
        let router = AppRouter(gate: AllowAllDeepLinkGate(), initialPhase: phase)

        router.requireTermsReagreement()

        #expect(router.phase == phase)
        #expect(router.authPath.isEmpty)
    }

    @Test("재동의 화면을 보는 동안만 재동의 중이다")
    func isReagreeingToTerms_untilSignOut_isTrue() {
        let router = Self.readyRouter(phase: .signedIn)
        #expect(!router.isReagreeingToTerms)

        router.requireTermsReagreement()
        #expect(router.isReagreeingToTerms)

        router.signOut()
        #expect(!router.isReagreeingToTerms)
        #expect(router.authPath.isEmpty)
    }

    @Test("재동의를 마치면 탭으로 돌아가고 로그인 흐름 스택을 비운다")
    func completeSignIn_afterReagreementRequired_returnsToTabs() {
        let router = Self.readyRouter(phase: .signedIn)
        router.requireTermsReagreement()

        router.completeSignIn()

        #expect(router.phase == .signedIn)
        #expect(router.authPath.isEmpty)
    }

    @Test("재동의 중에 온 링크는 탭이 다시 보일 때까지 보류한다")
    func handle_duringReagreement_keepsStateUntilReady() throws {
        let router = Self.readyRouter(phase: .signedIn)
        router.requireTermsReagreement()

        try router.handle(Self.url("travelplanner://home/trips/1"))

        #expect(router[path: .home].isEmpty)
    }

    @Test("로그인 뒤에는 로그인 흐름 스택에 쓰지 않는다")
    func authPath_setWhenSignedIn_isIgnored() {
        let router = AppRouter(gate: AllowAllDeepLinkGate(), initialPhase: .signedIn)

        router.authPath = [.login(.termsAgreement(.reagreement))]

        #expect(router.authPath.isEmpty)
    }

    private static func readyRouter(phase: LaunchPhase) -> AppRouter {
        let router = AppRouter(gate: AllowAllDeepLinkGate(), initialPhase: phase)
        router.markReady()
        return router
    }

    private static func url(_ string: String) throws -> URL {
        try #require(URL(string: string))
    }
}
