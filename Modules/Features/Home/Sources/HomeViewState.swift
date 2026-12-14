//
//  HomeViewState.swift
//  Home
//

/// 홈 화면이 그리는 값.
///
/// 화면 본문은 이 표시용 값만 받는다. 문자열은 이미 사람이 읽는 형태다.
/// 서버 목록에서 만드는 변환은 `HomeViewState+Domain` 에 있다.
public struct HomeViewState: Hashable, Sendable {
    public init(nickname: String?, trips: [HomeTrip]) {
        self.nickname = nickname
        self.trips = trips
    }

    /// 인사말에 들어가는 내 닉네임. 읽지 못했으면 `nil` 이고 닉네임 없는 인사말을 쓴다.
    public let nickname: String?
    /// "내 여행" 카드. 끝나지 않은 여행이 출발일 빠른 순으로 먼저, 끝난 여행이 맨 뒤다.
    public let trips: [HomeTrip]

    /// 여행이 하나도 없는지. 홈은 이때 빈 상태 본문을 그린다.
    public var isEmpty: Bool {
        trips.isEmpty
    }
}
