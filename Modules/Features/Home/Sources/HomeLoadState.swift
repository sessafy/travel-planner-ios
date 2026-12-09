//
//  HomeLoadState.swift
//  Home
//

import Domain

/// 홈 목록을 불러오는 상태.
///
/// 새로고침은 `loaded` 를 유지한 채 `isRefreshing` 만 바꾼다. `.refreshable` 이 도는 동안 본문을
/// 로딩 화면으로 바꾸면 새로고침 작업이 취소되기 때문이고, 다시 읽기가 실패해도 화면이 비지 않게 하려는 것이다.
public enum HomeLoadState: Equatable, Sendable {
    /// 처음 읽는 중이다. 보여 줄 데이터가 없다.
    case loading
    case loaded(HomeViewState, isRefreshing: Bool)
    /// 처음 읽기가 실패했다. 다시 시도 버튼을 보여 준다.
    case failed(TripError)
}
