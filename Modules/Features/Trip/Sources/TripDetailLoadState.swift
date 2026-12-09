//
//  TripDetailLoadState.swift
//  Trip
//

import Domain

/// 여행 상세를 불러오는 상태.
///
/// 새로고침은 `loaded` 를 유지한 채 `isRefreshing` 만 바꾼다. 다시 읽기가 실패해도 화면이 비지 않는다.
public enum TripDetailLoadState: Equatable, Sendable {
    /// 처음 읽는 중이다.
    case loading
    case loaded(TripDetailViewState, isRefreshing: Bool)
    /// 처음 읽기가 실패했다.
    case failed(TripError)
}
