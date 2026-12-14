//
//  TripConfirmedViewModel.swift
//  Trip
//

import Domain
import Foundation
import Observation

/// 확정 완료 화면의 상태(결정 S9). 여행과 일정을 읽어 요약과 초대 링크를 만든다.
@MainActor
@Observable
public final class TripConfirmedViewModel {
    /// - Parameter inviteLinkScheme: 초대 링크의 커스텀 스킴. App 이 Info.plist 값을 넘긴다.
    public convenience init(
        tripID: TripID,
        tripRepository: any TripRepository,
        scheduleRepository: any ScheduleRepository,
        inviteLinkScheme: String
    ) {
        self.init(
            tripID: tripID,
            tripRepository: tripRepository,
            scheduleRepository: scheduleRepository,
            inviteLinkScheme: inviteLinkScheme,
            calendar: TripCalendar.seoul
        )
    }

    init(
        tripID: TripID,
        tripRepository: any TripRepository,
        scheduleRepository: any ScheduleRepository,
        inviteLinkScheme: String,
        calendar: Calendar
    ) {
        self.tripID = tripID
        self.tripRepository = tripRepository
        self.scheduleRepository = scheduleRepository
        self.inviteLinkScheme = inviteLinkScheme
        self.calendar = calendar
    }

    public let tripID: TripID
    public private(set) var state: TripScheduleLoadState = .loading
    /// 요약 카드의 값. 읽기 전에는 `nil` 이다.
    public private(set) var trip: TripDetailViewState?
    /// 링크 복사의 값. `trip` 과 함께 채워진다.
    public private(set) var invite: TripInviteViewState?

    /// 읽기 실패에서 "다시 시도" 를 보일지. 없는 여행은 다시 읽어도 같으므로 숨긴다(R1-5).
    var canRetry: Bool {
        guard case let .failed(error) = state else { return false }
        return error != .notFound
    }

    @ObservationIgnored private let tripRepository: any TripRepository
    @ObservationIgnored private let scheduleRepository: any ScheduleRepository
    @ObservationIgnored private let inviteLinkScheme: String
    @ObservationIgnored private let calendar: Calendar

    /// 화면이 나타날 때와 "다시 시도" 에서 부른다. 둘 다 성공해야 그린다.
    public func load() async {
        state = .loading
        let tripID = tripID
        let tripRepository = tripRepository
        let scheduleRepository = scheduleRepository
        async let detail = TripResult.of { () async throws(TripError) in
            try await tripRepository.fetchTrip(id: tripID)
        }
        async let schedule = TripResult.of { () async throws(TripError) in
            try await scheduleRepository.fetchSchedule(tripID: tripID)
        }
        let results = await (detail, schedule)
        // 화면이 사라져 취소됐으면 결과를 버린다. 취소도 `.unavailable` 로 오므로 실패 화면을 그리면 안 된다.
        guard !Task.isCancelled else { return }
        do {
            let loadedDetail = try results.0.get()
            let loadedSchedule = try results.1.get()
            trip = TripDetailViewState(
                detail: loadedDetail,
                candidates: [],
                status: nil,
                schedule: loadedSchedule,
                calendar: calendar
            )
            invite = TripInviteViewState(detail: loadedDetail, scheme: inviteLinkScheme)
            state = .loaded
        } catch {
            state = .failed(error)
        }
    }
}
