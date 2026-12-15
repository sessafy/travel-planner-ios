//
//  TripScheduleReorderUpdate.swift
//  Trip
//

import Domain

/// `TripScheduleReorderList` 가 새 입력을 받았을 때 스냅샷을 어떻게 맞출지. UIKit 호출과 떼어 단위 테스트한다.
enum TripScheduleReorderUpdate: Equatable {
    /// 손잡이를 잡고 있어 미룬다. 놓은 뒤 `AfterDrop` 으로 정한다(위험 R5).
    case deferUntilDrop
    /// 새 순서로 스냅샷을 apply 한다. `reconfiguring` 은 앞뒤에 모두 있는 항목이다(번호·연결선·이름을 다시 그린다).
    case apply(animated: Bool, reconfiguring: [ScheduleItemID])

    /// - Parameters:
    ///   - current: 지금 화면의 순서.
    ///   - next: 새로 받은 순서.
    ///   - isReordering: 손잡이를 잡고 있는지.
    static func onInput(current: [ScheduleItemID], next: [ScheduleItemID], isReordering: Bool) -> Self {
        guard !isReordering else { return .deferUntilDrop }
        let kept = Set(current)
        let nextSet = Set(next)
        // 일부 항목만 늘거나 줄었을 때만 움직임을 보인다. 날짜 탭을 바꿔 전부 바뀌면(겹침 없음) 그냥 갈아 끼운다.
        let animated = kept != nextSet && !kept.isDisjoint(with: nextSet)
        return .apply(animated: animated, reconfiguring: next.filter { kept.contains($0) })
    }

    /// 손을 놓은 뒤 할 일.
    enum AfterDrop: Equatable {
        /// 놓인 순서를 두고 번호·연결선만 다시 그린다. 바깥이 곧 같은 순서를 넘긴다.
        case renumber
        /// 받아 둔 최신 입력으로 맞춘다.
        case applyLatest
        /// 순서가 바뀌었는데 아직 바깥에 알리지 않았다. 곧 올 `didReorder` 가 다시 정한다.
        case waitForReport

        /// 이 결정 뒤 `didReorder` 가 올 때까지 새 입력을 미룰지. 그 사이 입력은 놓기 전의 옛 순서다(결정 T11).
        var defersNextInput: Bool {
            self == .waitForReport
        }

        /// 놓은 뒤 처리가 컬렉션 뷰 커밋에 막혔을 때 다시 시도할지(결정 T14).
        /// - Parameters:
        ///   - isHandleHeld: 손으로 다시 잡았다. 그 끌기의 놓기가 다시 부르므로 시도하지 않는다.
        ///   - retriesLeft: 남은 횟수.
        /// - Returns: 다시 시도할 때 넘길 남은 횟수. 시도하지 않으면 `nil`.
        static func retriesAfterBlock(isHandleHeld: Bool, retriesLeft: Int) -> Int? {
            guard !isHandleHeld, retriesLeft > 0 else { return nil }
            return retriesLeft - 1
        }

        /// - Parameters:
        ///   - dropped: 놓은 뒤 화면의 순서.
        ///   - latest: 바깥이 마지막으로 넘긴 순서. 놓은 직후라 아직 옛 값일 수 있다.
        ///   - started: 끌기를 시작할 때의 순서. 모르면 `nil`.
        ///   - reported: 이번 끌기로 바깥에 알린 순서. 같은 자리에 놓아 알리지 않았으면 `nil`.
        ///   - hasPendingUpdate: 끄는 중에 입력이 들어와 미뤄 뒀는지.
        static func decide(
            dropped: [ScheduleItemID],
            latest: [ScheduleItemID],
            started: [ScheduleItemID]?,
            reported: [ScheduleItemID]?,
            hasPendingUpdate: Bool
        ) -> Self {
            // 셀 상태 변화가 `didReorder` 보다 먼저 오면 순서는 바뀌었는데 알린 순서가 없다.
            if reported == nil, let started, started != dropped {
                return .waitForReport
            }
            // 미룬 입력이 없으면 화면이 곧 최신이다.
            guard hasPendingUpdate, dropped != latest else { return .renumber }
            // 항목이 늘거나 줄었으면 놓인 순서를 지킬 수 없다(바깥도 순서 저장을 받지 않는다).
            guard Set(dropped) == Set(latest) else { return .applyLatest }
            // 방금 알린 순서면 바깥이 곧 그 순서를 넘긴다. 옛 입력으로 apply 하면 잠깐 옛 순서로 튄다(R1-5).
            return reported == dropped ? .renumber : .applyLatest
        }
    }
}
