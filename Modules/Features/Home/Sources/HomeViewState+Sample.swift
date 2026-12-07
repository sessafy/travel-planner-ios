//
//  HomeViewState+Sample.swift
//  Home
//

import Foundation
import TripInterface

/// 시안(노드 86:1249)과 같은 값. 데모·프리뷰와 서버 연동 전 앱 화면에 쓴다.
public extension HomeViewState {
    static let sample = HomeViewState(
        nickname: String(localized: "여행가는구름", bundle: .module),
        plannedTrips: [
            HomePlannedTrip(
                id: TripID(SampleID.gangneung),
                title: String(localized: "강릉 바다 보러 가자", bundle: .module),
                summary: String(localized: "강원 강릉 · 12.27 - 12.29", bundle: .module),
                memberSummary: String(localized: "4/4명", bundle: .module)
            ),
            HomePlannedTrip(
                id: TripID(SampleID.jeju),
                title: String(localized: "제주 답사", bundle: .module),
                summary: String(localized: "제주 서귀포시 · 02.03 - 02.06", bundle: .module),
                memberSummary: String(localized: "1/4명", bundle: .module)
            ),
        ],
        confirmedTrips: [
            HomeConfirmedTrip(
                id: TripID(SampleID.gyeongju),
                title: String(localized: "경주 1박 2일", bundle: .module),
                summary: String(localized: "경북 경주 · 01.10 - 01.11 · 장소 7곳", bundle: .module)
            ),
        ]
    )
}

public extension HomeViewState {
    /// 여행이 하나도 없는 홈(시안 86:1476).
    static let emptySample = HomeViewState(
        nickname: String(localized: "여행가는구름", bundle: .module),
        plannedTrips: [],
        confirmedTrips: []
    )
}

private enum SampleID {
    static let gangneung = "gangneung-sea"
    static let jeju = "jeju-scouting"
    static let gyeongju = "gyeongju-1n2d"
}
