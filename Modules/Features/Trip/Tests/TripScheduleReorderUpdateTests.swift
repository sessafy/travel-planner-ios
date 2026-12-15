//
//  TripScheduleReorderUpdateTests.swift
//  TripTests
//

import Domain
import Testing
@testable import Trip

/// 순서 바꾸기 목록의 스냅샷 판단(리뷰 R1-1, R1-5, R1-6).
@Suite("TripScheduleReorderUpdate")
struct TripScheduleReorderUpdateTests {
    private let first = ScheduleItemID(1)
    private let second = ScheduleItemID(2)
    private let third = ScheduleItemID(3)
    private let otherDay = ScheduleItemID(10)

    // MARK: 입력을 받았을 때

    @Test
    func onInput_끄는중_미룬다() {
        let update = TripScheduleReorderUpdate.onInput(
            current: [first, second],
            next: [second, first],
            isReordering: true
        )

        #expect(update == .deferUntilDrop)
    }

    @Test
    func onInput_같은항목순서만바뀜_애니메이션없이모두다시그린다() {
        let update = TripScheduleReorderUpdate.onInput(
            current: [first, second],
            next: [second, first],
            isReordering: false
        )

        #expect(update == .apply(animated: false, reconfiguring: [second, first]))
    }

    @Test
    func onInput_일부항목이빠짐_애니메이션하고남은항목만다시그린다() {
        let update = TripScheduleReorderUpdate.onInput(
            current: [first, second, third],
            next: [first, third],
            isReordering: false
        )

        #expect(update == .apply(animated: true, reconfiguring: [first, third]))
    }

    @Test
    func onInput_날짜를바꿔전부바뀜_애니메이션하지않는다() {
        let update = TripScheduleReorderUpdate.onInput(current: [first, second], next: [otherDay], isReordering: false)

        #expect(update == .apply(animated: false, reconfiguring: []))
    }

    @Test
    func onInput_처음그림_애니메이션하지않는다() {
        let update = TripScheduleReorderUpdate.onInput(current: [], next: [first, second], isReordering: false)

        #expect(update == .apply(animated: false, reconfiguring: []))
    }

    // MARK: 놓은 뒤

    @Test
    func afterDrop_미룬입력없음_번호만다시매긴다() {
        let decision = TripScheduleReorderUpdate.AfterDrop.decide(
            dropped: [second, first],
            latest: [first, second],
            started: [first, second],
            reported: [second, first],
            hasPendingUpdate: false
        )

        #expect(decision == .renumber)
    }

    @Test
    func afterDrop_미룬입력이방금알린순서보다옛값_번호만다시매긴다() {
        let decision = TripScheduleReorderUpdate.AfterDrop.decide(
            dropped: [second, first],
            latest: [first, second],
            started: [first, second],
            reported: [second, first],
            hasPendingUpdate: true
        )

        #expect(decision == .renumber)
    }

    @Test
    func afterDrop_미룬입력이놓인순서와같음_번호만다시매긴다() {
        let decision = TripScheduleReorderUpdate.AfterDrop.decide(
            dropped: [second, first],
            latest: [second, first],
            started: [first, second],
            reported: [second, first],
            hasPendingUpdate: true
        )

        #expect(decision == .renumber)
    }

    @Test
    func afterDrop_시작순서를모름_알림을기다리지않는다() {
        let decision = TripScheduleReorderUpdate.AfterDrop.decide(
            dropped: [second, first],
            latest: [first, second],
            started: nil,
            reported: nil,
            hasPendingUpdate: false
        )

        #expect(decision == .renumber)
    }

    @Test
    func afterDrop_미룬입력의항목이다름_최신입력으로맞춘다() {
        let decision = TripScheduleReorderUpdate.AfterDrop.decide(
            dropped: [second, first],
            latest: [first, second, third],
            started: [first, second],
            reported: [second, first],
            hasPendingUpdate: true
        )

        #expect(decision == .applyLatest)
    }

    @Test
    func afterDrop_같은자리에놓았고미룬입력의순서가다름_최신입력으로맞춘다() {
        let decision = TripScheduleReorderUpdate.AfterDrop.decide(
            dropped: [first, second],
            latest: [second, first],
            started: [first, second],
            reported: nil,
            hasPendingUpdate: true
        )

        #expect(decision == .applyLatest)
    }

    @Test
    func afterDrop_순서가바뀌었는데아직알리지않음_알림을기다린다() {
        let decision = TripScheduleReorderUpdate.AfterDrop.decide(
            dropped: [second, first],
            latest: [first, second],
            started: [first, second],
            reported: nil,
            hasPendingUpdate: true
        )

        #expect(decision == .waitForReport)
    }

    @Test
    func retriesAfterBlock_남은횟수있음_하나줄여다시시도한다() {
        #expect(TripScheduleReorderUpdate.AfterDrop.retriesAfterBlock(isHandleHeld: false, retriesLeft: 3) == 2)
    }

    @Test
    func retriesAfterBlock_다시잡음_시도하지않는다() {
        #expect(TripScheduleReorderUpdate.AfterDrop.retriesAfterBlock(isHandleHeld: true, retriesLeft: 3) == nil)
    }

    @Test
    func retriesAfterBlock_횟수소진_시도하지않는다() {
        #expect(TripScheduleReorderUpdate.AfterDrop.retriesAfterBlock(isHandleHeld: false, retriesLeft: 0) == nil)
    }

    @Test
    func defersNextInput_알림을기다림_미룬다() {
        #expect(TripScheduleReorderUpdate.AfterDrop.waitForReport.defersNextInput)
    }

    @Test(arguments: [TripScheduleReorderUpdate.AfterDrop.renumber, .applyLatest])
    func defersNextInput_결정이끝남_미루지않는다(decision: TripScheduleReorderUpdate.AfterDrop) {
        #expect(!decision.defersNextInput)
    }
}
