//
//  TripInvitationOutcome.swift
//  Trip
//

/// 초대 코드를 조회한 결과. 어느 화면을 띄울지 정한다.
public enum TripInvitationOutcome: Hashable, Sendable {
    /// 참여할 수 있다. 초대 진입(7.1)을 보인다.
    case open(TripInvitationViewState)
    /// 이미 확정된 여행이다. 읽기 전용 일정(7.5)을 보인다.
    case confirmed(TripCompanionScheduleViewState)
    /// 참여할 수 없다. 공통 오류(9.x)를 보인다.
    case unavailable(TripInvitationError)
}
