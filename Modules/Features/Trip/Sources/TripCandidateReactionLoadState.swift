//
//  TripCandidateReactionLoadState.swift
//  Trip
//

import Domain

/// 동행자 반응 화면을 불러오는 상태.
public enum TripCandidateReactionLoadState: Equatable, Sendable {
    /// 처음 읽는 중이다.
    case loading
    case loaded
    /// 처음 읽기가 실패했다.
    case failed(TripError)
}
