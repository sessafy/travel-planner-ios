//
//  LatestRequestGateTests.swift
//  DomainTests
//

import Domain
import Testing

@MainActor
@Suite("LatestRequestGate")
struct LatestRequestGateTests {
    @Test
    func isLatest_나중요청이시작됨_앞요청은false() {
        let gate = LatestRequestGate()
        let first = gate.begin()

        let second = gate.begin()

        #expect(!gate.isLatest(first))
        #expect(gate.isLatest(second))
    }

    @Test
    func consumeAlertsFailure_밀린요청이알림요청_최신이이어받는다() {
        let gate = LatestRequestGate()
        _ = gate.begin(alertsFailure: true)
        _ = gate.begin(alertsFailure: false)

        #expect(gate.consumeAlertsFailure())
    }

    @Test
    func consumeAlertsFailure_꺼낸뒤_비운다() {
        let gate = LatestRequestGate()
        _ = gate.begin(alertsFailure: true)
        _ = gate.consumeAlertsFailure()

        #expect(!gate.consumeAlertsFailure())
    }

    /// 회귀하면 실패 대신 끝없이 기다리므로 시간 제한으로 실패로 바꾼다.
    @Test(.timeLimit(.minutes(1)))
    func waitForLatest_최신이끝났으면_바로돌아온다() async {
        let gate = LatestRequestGate()
        let request = gate.begin()
        gate.finish(request)
        var returned = false

        await gate.waitForLatest()
        returned = true

        #expect(returned)
    }

    @Test(.timeLimit(.minutes(1)))
    func waitForLatest_최신이끝나면_풀린다() async {
        let gate = LatestRequestGate()
        _ = gate.begin()
        let latest = gate.begin()
        var released = false
        let waiting = Task {
            await gate.waitForLatest()
            released = true
        }
        // 같은 MainActor 에서 대기 Task 가 먼저 돌도록 한 번 양보한다. 바로 돌아오도록 망가졌다면 이때 풀려 아래 단언이
        // 실패한다. 맞게 동작하면 대기 Task 가 이미 돌았든 아니든 아직 풀리지 않았다.
        await Task.yield()
        #expect(!released)

        gate.finish(latest)
        await waiting.value

        #expect(released)
    }

    @Test(.timeLimit(.minutes(1)))
    func waitForLatest_최신이끝난뒤밀린요청이끝남_바로돌아온다() async {
        let gate = LatestRequestGate()
        let stale = gate.begin()
        let latest = gate.begin()
        gate.finish(latest)
        gate.finish(stale)
        var returned = false

        await gate.waitForLatest()
        returned = true

        #expect(returned)
    }

    @Test(.timeLimit(.minutes(1)))
    func waitForLatest_밀린요청만끝남_계속기다린다() async {
        let gate = LatestRequestGate()
        let stale = gate.begin()
        let latest = gate.begin()
        var released = false
        let waiting = Task {
            await gate.waitForLatest()
            released = true
        }
        // 대기 Task 가 먼저 등록되도록 양보하고, 잘못 풀렸다면 이어서 돌도록 한 번 더 양보한다.
        await Task.yield()
        gate.finish(stale)
        await Task.yield()
        #expect(!released)

        gate.finish(latest)
        await waiting.value

        #expect(released)
    }
}
