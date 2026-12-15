//
//  TripScheduleItemRemoveViewModel.swift
//  Trip
//

import Domain
import Observation

/// 일정 항목 빼기 확인 팝업의 상태와 동작(결정 D4, D7).
///
/// 빼면 후보는 남는다. 뺀 뒤 팝업을 닫는 일은 생성할 때 받은 `onRemoved` 로 띄운 쪽(App)에 맡긴다.
/// 상세는 변경 알림(`.scheduleChanged`)으로 다시 읽는다.
@MainActor
@Observable
public final class TripScheduleItemRemoveViewModel {
    /// - Parameter onRemoved: 일정에서 뺐을 때.
    public init(
        tripID: TripID,
        itemID: ScheduleItemID,
        scheduleRepository: any ScheduleRepository,
        onRemoved: @escaping () -> Void
    ) {
        self.tripID = tripID
        self.itemID = itemID
        self.scheduleRepository = scheduleRepository
        self.onRemoved = onRemoved
    }

    public let tripID: TripID
    public let itemID: ScheduleItemID
    /// 빼는 중이다. 진행 중에는 다시 부르지 않는다.
    public private(set) var isRemoving = false
    /// 알림으로 보여 줄 빼기 실패. 알림을 닫을 때 `dismissFailure()` 로 지운다.
    public private(set) var failure: TripError?

    @ObservationIgnored private let scheduleRepository: any ScheduleRepository
    @ObservationIgnored private let onRemoved: () -> Void

    /// "삭제". 성공하면 `onRemoved` 를 부른다.
    public func remove() async {
        guard !isRemoving else { return }
        isRemoving = true
        defer { isRemoving = false }
        do {
            try await scheduleRepository.removeScheduleItem(tripID: tripID, itemID: itemID)
        } catch {
            failure = error
            return
        }
        onRemoved()
    }

    /// 실패 알림을 닫았을 때. 이미 빠진 항목(`.scheduleItemNotFound`)이면 다시 눌러도 같은 실패라 팝업도 닫는다.
    public func dismissFailure() {
        let dismissed = failure
        failure = nil
        if dismissed == .scheduleItemNotFound {
            onRemoved()
        }
    }
}
