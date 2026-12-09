//
//  TripRole.swift
//  Domain
//

/// 여행 안에서의 역할.
public enum TripRole: Equatable, Sendable {
    /// 여행을 만든 사람. 수정·삭제할 수 있고 나갈 수 없다.
    case planner
    /// 초대받아 참여한 사람. 나갈 수 있다.
    case companion
}
