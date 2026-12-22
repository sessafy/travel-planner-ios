//
//  TripInvitationViewModel.swift
//  Trip
//

import Domain
import Foundation
import Observation

/// 초대 화면의 상태와 동작. 초대를 조회하고, 참여하고, 확정 여행에 참여한 뒤에는 나간다.
///
/// 화면 이동은 하지 않는다. `join()` 결과로 화면이 후보 반응 화면을 push 한다(결정 I7).
/// 확정된 여행에 참여하면 일정을 읽어 같은 화면을 읽기 전용 일정으로 바꾼다(결정 I3, S10).
/// 그 화면에서 나가면 `leave()` 결과로 화면이 모달을 닫는다.
@MainActor
@Observable
public final class TripInvitationViewModel {
    public convenience init(
        code: String,
        invitationRepository: any InvitationRepository,
        tripRepository: any TripRepository,
        scheduleRepository: any ScheduleRepository
    ) {
        self.init(
            code: code,
            invitationRepository: invitationRepository,
            tripRepository: tripRepository,
            scheduleRepository: scheduleRepository,
            calendar: TripCalendar.seoul
        )
    }

    init(
        code: String,
        invitationRepository: any InvitationRepository,
        tripRepository: any TripRepository,
        scheduleRepository: any ScheduleRepository,
        calendar: Calendar
    ) {
        self.code = code
        self.invitationRepository = invitationRepository
        self.tripRepository = tripRepository
        self.scheduleRepository = scheduleRepository
        self.calendar = calendar
    }

    public private(set) var state: TripInvitationLoadState = .loading
    /// 참여 요청 중이다. 진행 중에는 다시 부르지 않는다.
    public private(set) var isJoining = false
    /// 알림으로 보여 줄 참여 실패. 연결 실패만 여기로 오고 화면은 진입에 둔다. 알림을 닫으면 `nil` 로 되돌린다.
    public var failure: TripInvitationError?
    /// 확정 여행에 참여한 뒤 일정을 읽지 못했다. 참여는 끝났으므로 빈 일정을 그리고 알림만 띄운다.
    /// 알림을 닫으면 `nil` 로 되돌린다.
    public var scheduleFailure: TripError?
    /// 확정 여행에서 나가는 중이거나 이미 나갔다. 그동안에는 다시 부르지 않는다.
    public private(set) var isLeaving = false
    /// 알림으로 보여 줄 나가기 실패. 화면은 일정에 둔다. 알림을 닫으면 `nil` 로 되돌린다.
    public var leaveFailure: TripError?

    @ObservationIgnored private let code: String
    @ObservationIgnored private let invitationRepository: any InvitationRepository
    @ObservationIgnored private let tripRepository: any TripRepository
    @ObservationIgnored private let scheduleRepository: any ScheduleRepository
    @ObservationIgnored private let calendar: Calendar

    /// 화면이 나타날 때와 "다시 시도" 에서 부른다.
    ///
    /// 참여 화면(`.joinedConfirmed`)이거나 이미 참여한 여행(`.alreadyJoined`)이면 다시 읽지 않는다. 진입 화면이면 화면을 둔 채 다시 읽어 성공할 때만 값을 바꾼다
    /// (후보 반응 화면에서 돌아왔을 때 인원 등을 최신으로). 그사이 연결이 끊겨도 오류 화면으로 바꾸지 않는다.
    /// 처음 읽기와 실패 화면의 "다시 시도" 는 진행 표시부터 그린다.
    public func load() async {
        switch state {
        case .joinedConfirmed, .alreadyJoined:
            return
        case .entry:
            await refreshEntry()
            return
        case .loading, .failed:
            break
        }
        state = .loading
        let result = await fetchInitialState()
        // 화면이 사라져 취소됐으면 결과를 버린다. 취소도 `.unavailable` 로 오므로 오류 화면을 그리면 안 된다.
        guard !Task.isCancelled else { return }
        state = result
    }

    /// 초대를 조회하고 이미 참여한 여행인지 본다.
    ///
    /// 미리보기에는 내가 멤버인지가 없어 여행을 읽어 본다. 멤버가 아니면 `.notFound` 다.
    private func fetchInitialState() async -> TripInvitationLoadState {
        let preview: InvitationPreview
        do {
            preview = try await invitationRepository.previewInvitation(code: code)
        } catch {
            return .failed(TripInvitationError(error))
        }
        do {
            _ = try await tripRepository.fetchTrip(id: preview.tripID)
            return .alreadyJoined(preview.tripID)
        } catch .notFound {
            return .entry(TripInvitationViewState(preview: preview, calendar: calendar))
        } catch {
            // 멤버인지 모르는 채 참여 화면을 보이지 않는다. 다시 시도하면 된다.
            return .failed(.network)
        }
    }

    /// 참여 여부는 다시 보지 않는다. 그사이 참여했더라도 "참여하기" 는 실패 없이 같은 여행으로 이어진다.
    /// 진입 화면을 둔 채 다시 읽는다. 그사이 참여로 화면이 바뀌었으면(오류·확정 일정) 결과를 버린다.
    private func refreshEntry() async {
        let preview: InvitationPreview
        do {
            preview = try await invitationRepository.previewInvitation(code: code)
        } catch {
            // 진입 화면은 이미 읽은 값으로 쓸 수 있고 "참여하기" 가 서버에서 다시 판정한다. 실패는 화면에 알리지 않는다.
            return
        }
        guard !Task.isCancelled, case .entry = state else { return }
        state = .entry(TripInvitationViewState(preview: preview, calendar: calendar))
    }

    /// 여행에 참여한다. 버튼의 Task 에서 부른다.
    ///
    /// - Returns: 화면이 할 일. 진행 중이거나 진입 화면이 아니거나 실패하면 `nil` 이다.
    ///   연결 실패는 `failure` 알림을 띄우고, 나머지 실패(삭제·인원 초과·없는 코드)는 오류 화면으로 바꾼다(결정 I6).
    public func join() async -> TripJoinResult? {
        guard !isJoining, case .entry = state else { return nil }
        isJoining = true
        defer { isJoining = false }
        let detail: TripDetail
        do {
            detail = try await invitationRepository.joinTrip(code: code)
        } catch {
            apply(joinFailure: TripInvitationError(error))
            return nil
        }
        switch detail.phase {
        case .collecting:
            return .reactions(detail.id)
        case .confirmed:
            // 참여는 끝났다. 일정을 읽는 동안 "참여하기" 가 진행 중으로 남지 않게 화면부터 바꾸고 일정을 채운다(R1-7).
            state = .joinedConfirmed(TripCompanionScheduleViewState(detail: detail, schedule: nil, calendar: calendar))
            isJoining = false
            let schedule = await confirmedSchedule(tripID: detail.id)
            state = .joinedConfirmed(TripCompanionScheduleViewState(
                detail: detail,
                schedule: schedule,
                calendar: calendar
            ))
            return .confirmed
        }
    }

    /// 참여한 확정 여행의 일정. 읽는 동안 화면은 빈 일정이다. 못 읽으면 `scheduleFailure` 알림을 띄우고 `nil`(빈 일정)이다.
    private func confirmedSchedule(tripID: TripID) async -> TripSchedule? {
        do {
            return try await scheduleRepository.fetchSchedule(tripID: tripID)
        } catch {
            scheduleFailure = error
            return nil
        }
    }

    /// 참여한 확정 여행에서 나간다(동행자). 버튼의 Task 에서 부른다. 상세의 `TripDetailViewModel.leave()` 와 같은 경로다.
    ///
    /// - Returns: 나갔으면 `true`. 화면이 모달을 닫는다. 진행 중이거나 일정 화면이 아니거나 실패하면 `false` 이고,
    ///   실패는 `leaveFailure` 알림을 띄운다.
    public func leave() async -> Bool {
        guard !isLeaving, case let .joinedConfirmed(state) = state else { return false }
        isLeaving = true
        do {
            try await tripRepository.leaveTrip(id: state.trip.id)
        } catch {
            isLeaving = false
            leaveFailure = error
            return false
        }
        // 성공하면 모달이 닫히는 동안에도 버튼을 막아 둔다. 이 ViewModel 은 모달과 함께 사라진다.
        return true
    }

    private func apply(joinFailure error: TripInvitationError) {
        switch error {
        case .network:
            failure = error
        case .full, .invalidLink, .tripDeleted:
            state = .failed(error)
        }
    }
}
