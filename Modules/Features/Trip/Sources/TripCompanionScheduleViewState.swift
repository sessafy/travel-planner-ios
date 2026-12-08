//
//  TripCompanionScheduleViewState.swift
//  Trip
//

/// 동행자가 보는 확정 일정(7.5)의 값.
///
/// 계획자 표시는 `TripMember` 에 없으므로 닉네임을 따로 든다.
public struct TripCompanionScheduleViewState: Hashable, Sendable {
    public init(trip: TripDetailViewState, plannerNickname: String) {
        self.trip = trip
        self.plannerNickname = plannerNickname
    }

    public let trip: TripDetailViewState
    public let plannerNickname: String
}
