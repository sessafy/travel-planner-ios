//
//  TripScheduleLoadState.swift
//  Trip
//

import Domain

/// 일정·확정 시트와 확정 완료 화면을 불러오는 상태. 읽은 값은 각 ViewModel 이 따로 든다.
public enum TripScheduleLoadState: Equatable, Sendable {
    /// 처음 읽는 중이다.
    case loading
    case loaded
    /// 처음 읽기가 실패했다.
    case failed(TripError)
}
