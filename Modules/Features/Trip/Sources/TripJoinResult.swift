//
//  TripJoinResult.swift
//  Trip
//

import Domain

/// 초대로 참여한 뒤 화면이 할 일.
public enum TripJoinResult: Equatable, Sendable {
    /// 의견 받는 중인 여행이다. 후보 반응 화면을 push 한다.
    case reactions(TripID)
    /// 확정된 여행이다. 초대 화면이 이미 읽기 전용 일정으로 바뀌었다.
    case confirmed
}
