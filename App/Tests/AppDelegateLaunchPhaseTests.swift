//
//  AppDelegateLaunchPhaseTests.swift
//  TravelPlannerTests
//

import Testing
@testable import TravelPlanner

/// 실행 인자로 시작 단계를 고르는 분기. 깨져도 UI 스모크는 스플래시 1초 뒤 그대로 통과해 드러나지 않는다.
@MainActor
@Suite("AppDelegate 시작 단계")
struct AppDelegateLaunchPhaseTests {
    @Test("인자가 없으면 스플래시부터 시작한다")
    func initialPhase_noArguments_isSplash() {
        #expect(AppDelegate.initialPhase(arguments: []) == .splash)
    }

    @Test("건너뛰기 인자가 있으면 로그인 화면부터 시작한다")
    func initialPhase_skipOnboarding_isSignedOut() {
        #expect(AppDelegate.initialPhase(arguments: [UITestLaunchArgument.skipOnboarding]) == .signedOut)
    }
}
