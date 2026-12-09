//
//  HomeViewState.swift
//  Home
//

/// 홈 화면이 그리는 값.
///
/// 화면 본문은 이 표시용 값만 받는다. 문자열은 이미 사람이 읽는 형태다.
/// 서버 목록에서 만드는 변환은 `HomeViewState+Domain` 에 있다.
public struct HomeViewState: Hashable, Sendable {
    public init(nickname: String?, plannedTrips: [HomePlannedTrip], confirmedTrips: [HomeConfirmedTrip]) {
        self.nickname = nickname
        self.plannedTrips = plannedTrips
        self.confirmedTrips = confirmedTrips
    }

    /// 인사말에 들어가는 내 닉네임. 읽지 못했으면 `nil` 이고 닉네임 없는 인사말을 쓴다.
    public let nickname: String?
    public let plannedTrips: [HomePlannedTrip]
    public let confirmedTrips: [HomeConfirmedTrip]

    /// 계획 중·확정된 여행이 하나도 없는지. 홈은 이때 빈 상태 본문을 그린다.
    public var isEmpty: Bool {
        plannedTrips.isEmpty && confirmedTrips.isEmpty
    }
}
