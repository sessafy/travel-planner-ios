//
//  TripInviteLoadState.swift
//  Trip
//

import Domain

/// 계획자 초대 화면을 불러오는 상태.
public enum TripInviteLoadState: Equatable, Sendable {
    case loading
    case loaded(TripInviteViewState)
    case failed(TripError)
}
