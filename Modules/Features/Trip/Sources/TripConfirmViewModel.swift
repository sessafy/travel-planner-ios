//
//  TripConfirmViewModel.swift
//  Trip
//

import Domain
import Observation

/// 일정 확정 확인 시트의 상태와 동작(결정 S6).
///
/// 열 때 일정(날짜별 장소 수)과 반응 현황(아직 응답하지 않은 인원)을 함께 읽는다. 모든 날이 비었으면 확정을 막는다.
/// 동행자가 혼자인지는 상세 CTA 가 먼저 가른다(`TripConfirmEligibility`). 서버도 다시 검사하므로 409 는 시트 안 알림이다.
/// 확정 뒤 완료 화면으로 바꾸는 일은 생성할 때 받은 `onConfirmed` 로 띄운 쪽(App)에 맡긴다.
@MainActor
@Observable
public final class TripConfirmViewModel {
    /// - Parameter onConfirmed: 확정했을 때.
    public init(
        tripID: TripID,
        scheduleRepository: any ScheduleRepository,
        candidateRepository: any CandidateRepository,
        onConfirmed: @escaping () -> Void
    ) {
        self.tripID = tripID
        self.scheduleRepository = scheduleRepository
        self.candidateRepository = candidateRepository
        self.onConfirmed = onConfirmed
    }

    public let tripID: TripID
    public private(set) var state: TripScheduleLoadState = .loading
    /// 날짜별 일정. 빈 날도 있다.
    public private(set) var days: [TripScheduleDay] = []
    /// 아직 모든 후보에 반응하지 않은 멤버 수. 계획자도 센다.
    private(set) var unrespondedCount = 0
    /// 확정하는 중이다. 진행 중에는 다시 부르지 않는다.
    public private(set) var isConfirming = false
    /// 알림으로 보여 줄 확정 실패. 알림을 닫으면 `nil` 로 되돌린다.
    public var failure: TripError?

    @ObservationIgnored private let scheduleRepository: any ScheduleRepository
    @ObservationIgnored private let candidateRepository: any CandidateRepository
    @ObservationIgnored private let onConfirmed: () -> Void

    /// 모든 날에 장소가 없다. 서버가 `SCHEDULE_EMPTY` 로 거절하므로 확정을 막는다.
    var isScheduleEmpty: Bool {
        days.allSatisfy(\.places.isEmpty)
    }

    /// 읽기를 마쳤고, 일정이 비지 않았고, 확정 중이 아니다.
    public var canConfirm: Bool {
        state == .loaded && !isScheduleEmpty && !isConfirming
    }

    /// 화면이 나타날 때와 "다시 시도" 에서 부른다. 둘 다 성공해야 요약을 그린다.
    public func load() async {
        state = .loading
        let tripID = tripID
        let scheduleRepository = scheduleRepository
        let candidateRepository = candidateRepository
        async let schedule = TripResult.of { () async throws(TripError) in
            try await scheduleRepository.fetchSchedule(tripID: tripID)
        }
        async let status = TripResult.of { () async throws(TripError) in
            try await candidateRepository.fetchReactionStatus(tripID: tripID)
        }
        let results = await (schedule, status)
        // 화면이 사라져 취소됐으면 결과를 버린다. 취소도 `.unavailable` 로 오므로 실패 화면을 그리면 안 된다.
        guard !Task.isCancelled else { return }
        do {
            let loadedSchedule = try results.0.get()
            let loadedStatus = try results.1.get()
            days = loadedSchedule.days.map(TripScheduleDay.init)
            unrespondedCount = max(0, loadedStatus.memberCount - loadedStatus.respondedMemberCount)
            state = .loaded
        } catch {
            state = .failed(error)
        }
    }

    /// "확정하기". 성공하면 `onConfirmed` 를 부른다.
    public func confirm() async {
        guard canConfirm else { return }
        isConfirming = true
        defer { isConfirming = false }
        do {
            _ = try await scheduleRepository.confirmTrip(tripID: tripID)
        } catch {
            failure = error
            return
        }
        onConfirmed()
    }
}
