//
//  TripPhase.swift
//  Domain
//

/// 여행이 어느 단계에 있는지.
public enum TripPhase: Equatable, Sendable {
    /// 동행자 의견(후보·반응)을 받는 중이다.
    case collecting
    /// 일정이 확정됐다. 확정된 여행은 수정할 수 없다.
    case confirmed
}
