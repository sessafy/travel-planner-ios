//
//  AppContainerSessionPhaseTests.swift
//  TravelPlannerTests
//

import Domain
import Testing
@testable import TravelPlanner

@MainActor
@Suite("AppContainer 세션 상태 따르기")
struct AppContainerSessionPhaseTests {
    @Test("첫 상태가 로그인이면 스플래시를 탭으로 넘긴다")
    func follow_initialSignedIn_finishesSplashSignedIn() async {
        let session = SpySessionControlling(phase: .splash)

        await follow([.signedIn], session: session)

        #expect(session.finishSplashCalls == [true])
    }

    @Test("첫 상태가 로그아웃이면 스플래시를 로그인 화면으로 넘긴다")
    func follow_initialSignedOut_finishesSplashSignedOut() async {
        let session = SpySessionControlling(phase: .splash)

        await follow([.signedOut], session: session)

        #expect(session.finishSplashCalls == [false])
    }

    /// 스플래시 최소 시간이 끝나기 전에 넘기면 스플래시가 깜빡이고 사라진다.
    @Test("스플래시 대기가 끝난 뒤에 넘긴다")
    func follow_initialStatus_waitsForSplashFirst() async {
        let session = SpySessionControlling(phase: .splash)
        let probe = SplashProbe(session: session)

        await AppContainer.followSessionStatuses(
            Self.stream(of: [.signedIn]),
            session: session,
            notices: SessionNotices()
        ) {
            await probe.recordSplashEnd()
        }

        #expect(probe.finishCallsAtSplashEnd == 0)
        #expect(session.finishSplashCalls == [true])
    }

    @Test("탭을 보는 중 세션이 만료되면 로그인 화면으로 돌아간다")
    func follow_expiredWhileSignedIn_signsOut() async {
        let session = SpySessionControlling(phase: .signedIn)

        await follow([.signedIn, .expired], session: session)

        #expect(session.signOutCount == 1)
    }

    @Test("탭을 보는 중 로그아웃되면 로그인 화면으로 돌아간다")
    func follow_signedOutWhileSignedIn_signsOut() async {
        let session = SpySessionControlling(phase: .signedIn)

        await follow([.signedIn, .signedOut], session: session)

        #expect(session.signOutCount == 1)
    }

    /// 재동의 화면을 떠나며 끝낸 세션(`.signedOut`)이 로그인 흐름 스택을 비우면 안 된다.
    @Test("로그인 화면에서 온 로그아웃은 무시한다")
    func follow_signedOutWhileSignedOut_doesNothing() async {
        let session = SpySessionControlling(phase: .signedOut)

        await follow([.signedOut, .signedIn, .signedOut], session: session)

        #expect(session.signOutCount == 0)
    }

    /// 약관 재동의가 남은 로그인도 서버가 세션을 먼저 만든다. `.signedIn` 으로 탭을 열면 재동의를 건너뛴다.
    @Test("이후의 로그인 상태로는 탭을 열지 않는다")
    func follow_laterSignedIn_doesNotCompleteSignIn() async {
        let session = SpySessionControlling(phase: .signedOut)

        await follow([.signedOut, .signedIn], session: session)

        #expect(session.completeSignInCount == 0)
        #expect(session.finishSplashCalls == [false])
    }

    // MARK: - 만료 안내

    @Test("탭을 보는 중 만료되면 만료 토스트를 보인다")
    func follow_expiredWhileSignedIn_showsToast() async {
        let notices = SessionNotices()

        await follow([.signedIn, .expired], session: SpySessionControlling(phase: .signedIn), notices: notices)

        #expect(notices.toast != nil)
    }

    @Test("탭을 보는 중 로그아웃되면 토스트를 보이지 않는다")
    func follow_signedOutWhileSignedIn_noToast() async {
        let notices = SessionNotices()

        await follow([.signedIn, .signedOut], session: SpySessionControlling(phase: .signedIn), notices: notices)

        #expect(notices.toast == nil)
    }

    /// access token 이 만료된 채 로그아웃하면 `.expired` 가 먼저 온다. 사용자가 고른 로그아웃이라 안내하지 않는다.
    @Test("사용자 로그아웃 중 만료가 먼저 와도 토스트를 보이지 않고 표시를 소비한다")
    func follow_expiredDuringUserSignOut_noToast() async {
        let session = SpySessionControlling(phase: .signedIn)
        let notices = SessionNotices()
        notices.expectUserSignOut()

        await follow([.signedIn, .expired, .signedOut], session: session, notices: notices)

        #expect(session.signOutCount == 1)
        #expect(notices.toast == nil)
        #expect(!notices.isUserSignOutExpected)
    }

    @Test("로그인 화면에서 온 만료는 토스트를 보이지 않는다")
    func follow_expiredWhileSignedOut_noToast() async {
        let notices = SessionNotices()

        await follow([.signedOut, .expired], session: SpySessionControlling(phase: .signedOut), notices: notices)

        #expect(notices.toast == nil)
    }

    /// 재동의 화면에 남기면 끝난 세션으로 "다시 시도"만 되풀이하게 된다.
    @Test("재동의 중 만료되면 로그인 화면으로 돌아가고 토스트를 보인다")
    func follow_expiredDuringReagreement_signsOutWithToast() async {
        let session = SpySessionControlling(phase: .signedOut)
        session.isReagreeingToTerms = true
        let notices = SessionNotices()

        await follow([.signedOut, .signedIn, .expired], session: session, notices: notices)

        #expect(session.signOutCount == 1)
        #expect(notices.toast != nil)
    }

    /// 재동의 화면을 떠나며 스스로 끝낸 세션이다.
    @Test("재동의 중 로그아웃은 무시한다")
    func follow_signedOutDuringReagreement_doesNothing() async {
        let session = SpySessionControlling(phase: .signedOut)
        session.isReagreeingToTerms = true

        await follow([.signedOut, .signedIn, .signedOut], session: session)

        #expect(session.signOutCount == 0)
    }

    /// 로그아웃 표시가 남으면 다음 만료 안내를 삼킨다.
    @Test("로그아웃 표시를 소비한 뒤 다시 로그인해 만료되면 토스트를 보인다")
    func follow_expiredAfterConsumedSignOut_showsToast() async {
        let session = SpySessionControlling(phase: .signedIn)
        let notices = SessionNotices()
        notices.expectUserSignOut()
        await follow([.signedIn, .signedOut], session: session, notices: notices)

        session.phase = .signedIn
        await follow([.signedIn, .expired], session: session, notices: notices)

        #expect(notices.toast != nil)
    }

    /// 탭이 아닌 화면에서 로그아웃을 눌러 표시가 소비되지 않고 남아도, 다시 로그인한 뒤의 만료 안내를 삼키면 안 된다.
    /// 첫 `.signedOut` 은 스플래시 처리라 표시를 소비하지 않는다.
    @Test("소비되지 않은 로그아웃 표시가 남아도 재로그인 뒤 만료되면 토스트를 보인다")
    func follow_expiredAfterReSignInWithUnconsumedSignOut_showsToast() async {
        let notices = SessionNotices()
        notices.expectUserSignOut()
        // 스트림을 미리 채우므로 재로그인 뒤 탭 상태(.signedIn)를 시작값으로 둔다. 스파이의 finishSplash 는 phase 를 바꾸지 않는다.
        let session = SpySessionControlling(phase: .signedIn)

        await follow([.signedOut, .signedIn, .expired], session: session, notices: notices)

        #expect(notices.toast != nil)
    }

    private func follow(
        _ statuses: [SessionStatus],
        session: SpySessionControlling,
        notices: SessionNotices = SessionNotices()
    ) async {
        await AppContainer.followSessionStatuses(Self.stream(of: statuses), session: session, notices: notices) {}
    }

    /// `statuses` 를 차례로 보낸 뒤 끝나는 스트림.
    private static func stream(of statuses: [SessionStatus]) -> AsyncStream<SessionStatus> {
        let (stream, continuation) = AsyncStream<SessionStatus>.makeStream()
        for status in statuses {
            continuation.yield(status)
        }
        continuation.finish()
        return stream
    }
}

/// 스플래시 대기가 끝난 순간 스플래시가 이미 넘어갔는지 기록한다.
@MainActor
private final class SplashProbe {
    private let session: SpySessionControlling
    private(set) var finishCallsAtSplashEnd: Int?

    init(session: SpySessionControlling) {
        self.session = session
    }

    func recordSplashEnd() {
        finishCallsAtSplashEnd = session.finishSplashCalls.count
    }
}
