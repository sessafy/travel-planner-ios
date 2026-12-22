//
//  TripInvitationLoadState.swift
//  Trip
//

import Domain

/// 초대 화면의 상태.
public enum TripInvitationLoadState: Equatable, Sendable {
    /// 초대를 조회하는 중이다.
    case loading
    /// 초대 진입(7.1). 확정된 여행도 참여 전에는 이 화면이다.
    case entry(TripInvitationViewState)
    /// 이미 참여한 여행이다. 화면이 모달을 닫고 여행 상세로 간다.
    case alreadyJoined(TripID)
    /// 참여할 수 없다(공통 오류 9.x). 조회 실패와 참여 실패 모두 여기다.
    case failed(TripInvitationError)
    /// 확정된 여행에 참여했다. 읽기 전용 일정(7.5)을 보인다.
    case joinedConfirmed(TripCompanionScheduleViewState)
}
