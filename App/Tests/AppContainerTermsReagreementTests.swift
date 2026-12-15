//
//  AppContainerTermsReagreementTests.swift
//  TravelPlannerTests
//

import Testing
@testable import TravelPlanner

/// 약관 재동의 신호를 받으면 세션 창구에 재동의를 요청한다. 탭 단계인지는 라우터가 가린다(`AppRouterSessionTests`).
@MainActor
@Suite("AppContainer 약관 재동의 구독")
struct AppContainerTermsReagreementTests {
    @Test("신호를 받으면 재동의를 요청한다")
    func follow_signal_requiresReagreement() async {
        let session = SpySessionControlling(phase: .signedIn)

        await AppContainer.followTermsReagreementRequests(Self.requests(count: 1), session: session)

        #expect(session.requireTermsReagreementCount == 1)
    }

    /// 홈과 마이가 함께 실패하면 신호가 여러 번 온다. 한 번만 바꾸는 것은 라우터 몫이다.
    @Test("신호마다 재동의를 요청한다")
    func follow_twoSignals_requiresTwice() async {
        let session = SpySessionControlling(phase: .signedIn)

        await AppContainer.followTermsReagreementRequests(Self.requests(count: 2), session: session)

        #expect(session.requireTermsReagreementCount == 2)
    }

    @Test("신호가 없으면 아무것도 하지 않는다")
    func follow_noSignal_doesNothing() async {
        let session = SpySessionControlling(phase: .signedIn)

        await AppContainer.followTermsReagreementRequests(Self.requests(count: 0), session: session)

        #expect(session.requireTermsReagreementCount == 0)
        #expect(session.signOutCount == 0)
    }

    private static func requests(count: Int) -> AsyncStream<Void> {
        let (stream, continuation) = AsyncStream<Void>.makeStream()
        for _ in 0 ..< count {
            continuation.yield()
        }
        continuation.finish()
        return stream
    }
}
