//
//  SpySessionControlling.swift
//  TravelPlannerTests
//

@testable import TravelPlanner

/// 받은 호출을 기록하는 `SessionControlling`. 세션 상태·약관 재동의 구독 테스트가 함께 쓴다.
///
/// `phase` 는 테스트가 정한 값에서 시작하고, `signOut()` 이 로그인 화면으로 바꾼다.
@MainActor
final class SpySessionControlling: SessionControlling {
    var phase: LaunchPhase
    var isReagreeingToTerms = false
    private(set) var finishSplashCalls: [Bool] = []
    private(set) var completeSignInCount = 0
    private(set) var signOutCount = 0
    private(set) var requireTermsReagreementCount = 0

    init(phase: LaunchPhase) {
        self.phase = phase
    }

    func finishSplash(isSignedIn: Bool) {
        finishSplashCalls.append(isSignedIn)
    }

    func completeSignIn() {
        completeSignInCount += 1
    }

    func signOut() {
        signOutCount += 1
        phase = .signedOut
    }

    func requireTermsReagreement() {
        requireTermsReagreementCount += 1
    }
}
