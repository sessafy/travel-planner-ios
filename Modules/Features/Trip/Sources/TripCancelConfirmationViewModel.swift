//
//  TripCancelConfirmationViewModel.swift
//  Trip
//

import Domain
import Observation

/// 확정 취소 확인 시트의 동작(결정 S8).
///
/// 취소한 뒤 시트를 닫는 일은 생성할 때 받은 `onCancelled` 로 띄운 쪽(App)에 맡긴다. 상세·홈은 변경 알림으로 다시 읽는다.
@MainActor
@Observable
public final class TripCancelConfirmationViewModel {
    /// - Parameter onCancelled: 확정을 취소했을 때.
    public init(tripID: TripID, scheduleRepository: any ScheduleRepository, onCancelled: @escaping () -> Void) {
        self.tripID = tripID
        self.scheduleRepository = scheduleRepository
        self.onCancelled = onCancelled
    }

    public let tripID: TripID
    /// 취소하는 중이다. 진행 중에는 다시 부르지 않는다.
    public private(set) var isCancelling = false
    /// 알림으로 보여 줄 실패(이미 취소됨 포함). 알림을 닫으면 `nil` 로 되돌린다.
    public var failure: TripError?

    @ObservationIgnored private let scheduleRepository: any ScheduleRepository
    @ObservationIgnored private let onCancelled: () -> Void

    /// "확정 취소". 성공하면 `onCancelled` 를 부른다.
    public func cancelConfirmation() async {
        guard !isCancelling else { return }
        isCancelling = true
        defer { isCancelling = false }
        do {
            _ = try await scheduleRepository.cancelConfirmation(tripID: tripID)
        } catch {
            failure = error
            return
        }
        onCancelled()
    }
}
