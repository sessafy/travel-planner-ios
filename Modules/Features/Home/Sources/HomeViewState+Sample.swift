//
//  HomeViewState+Sample.swift
//  Home
//

import Domain
import Foundation

/// 시안(노드 86:1249)과 같은 값. 프리뷰와 테스트에 쓴다. 시안의 인원·장소 수는 목록 응답에 없어 뺐다.
public extension HomeViewState {
    static let sample = HomeViewState(
        nickname: String(localized: "여행가는구름", bundle: .module),
        plannedTrips: [
            HomePlannedTrip(
                id: TripID(SampleID.gangneung),
                title: String(localized: "강릉 바다 보러 가자", bundle: .module),
                summary: String(localized: "강원 강릉 · 12.27 - 12.29", bundle: .module),
                isEnded: false
            ),
            HomePlannedTrip(
                id: TripID(SampleID.jeju),
                title: String(localized: "제주 답사", bundle: .module),
                summary: String(localized: "제주 서귀포시 · 02.03 - 02.06", bundle: .module),
                isEnded: false
            ),
        ],
        confirmedTrips: [
            HomeConfirmedTrip(
                id: TripID(SampleID.gyeongju),
                title: String(localized: "경주 1박 2일", bundle: .module),
                summary: String(localized: "경북 경주 · 01.10 - 01.11", bundle: .module),
                isEnded: false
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
    static let gangneung: Int64 = 101
    static let jeju: Int64 = 104
    static let gyeongju: Int64 = 102
}
