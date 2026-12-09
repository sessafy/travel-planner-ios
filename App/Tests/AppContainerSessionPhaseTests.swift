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

        await AppContainer.followSessionStatuses(Self.stream(of: [.signedIn]), session: session) {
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

    private func follow(_ statuses: [SessionStatus], session: SpySessionControlling) async {
        await AppContainer.followSessionStatuses(Self.stream(of: statuses), session: session) {}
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

/// 받은 호출을 기록한다. `phase` 는 테스트가 정한 값을 그대로 돌려준다.
@MainActor
private final class SpySessionControlling: SessionControlling {
    let phase: LaunchPhase
    private(set) var finishSplashCalls: [Bool] = []
    private(set) var completeSignInCount = 0
    private(set) var signOutCount = 0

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
