//
//  TripDetailChangeQueueTests.swift
//  TripTests
//

import Testing
@testable import Trip

/// 읽는 동안 겹쳐 온 변경 알림을 한 번으로 모은다.
@MainActor
@Suite("TripDetailChangeQueue")
struct TripDetailChangeQueueTests {
    @Test
    func drain_읽는동안여러번더함_한번으로모아읽는다() async {
        let queue = TripDetailChangeQueue()
        var reloaded: [TripDetailPart] = []
        _ = queue.add(.trip)

        await queue.drain { parts in
            reloaded.append(parts)
            guard reloaded.count == 1 else { return }
            _ = queue.add(.candidates)
            _ = queue.add(.schedule)
            _ = queue.add(.candidates)
        }

        #expect(reloaded == [.trip, [.candidates, .schedule]])
    }

    @Test
    func add_처리중이면_새로시작하지않는다() {
        let queue = TripDetailChangeQueue()

        #expect(queue.add(.trip))
        #expect(!queue.add(.schedule))
    }

    @Test
    func add_처리가끝난뒤_다시시작한다() async {
        let queue = TripDetailChangeQueue()
        _ = queue.add(.trip)
        await queue.drain { _ in }

        #expect(queue.add(.schedule))
    }
}
