//
//  HomeViewState+Sample.swift
//  Home
//

import Domain
import Foundation

/// 시안(06_2.2 홈 · 여행 목록)과 같은 값. 프리뷰와 테스트에 쓴다.
public extension HomeViewState {
    static let sample = HomeViewState(
        nickname: String(localized: "여행가는구름", bundle: .module),
        trips: [
            HomeTrip(
                id: TripID(SampleID.gangneung),
                title: String(localized: "강릉 바다 보러 가자", bundle: .module),
                summary: String(localized: "강원 강릉 · 12.27 - 12.29", bundle: .module),
                status: .collecting,
                memberCount: SampleMembers.gangneung,
                maxMemberCount: SampleMembers.max
            ),
            HomeTrip(
                id: TripID(SampleID.gyeongju),
                title: String(localized: "경주 1박 2일", bundle: .module),
                summary: String(localized: "경북 경주 · 01.10 - 01.11", bundle: .module),
                status: .confirmed,
                memberCount: SampleMembers.gyeongju,
                maxMemberCount: SampleMembers.max
            ),
            HomeTrip(
                id: TripID(SampleID.jeju),
                title: String(localized: "제주 답사", bundle: .module),
                summary: String(localized: "제주 서귀포시 · 02.03 - 02.06", bundle: .module),
                status: .collecting,
                memberCount: SampleMembers.jeju,
                maxMemberCount: SampleMembers.max
            ),
            HomeTrip(
                id: TripID(SampleID.sokcho),
                title: String(localized: "속초 당일치기", bundle: .module),
                summary: String(localized: "강원 속초 · 11.15", bundle: .module),
                status: .ended,
                memberCount: SampleMembers.sokcho,
                maxMemberCount: SampleMembers.max
            ),
        ]
    )
}

public extension HomeViewState {
    /// 여행이 하나도 없는 홈(시안 05_2.1).
    static let emptySample = HomeViewState(
        nickname: String(localized: "여행가는구름", bundle: .module),
        trips: [HomeTrip]()
    )
}

private enum SampleID {
    static let gangneung: Int64 = 101
    static let gyeongju: Int64 = 102
    static let sokcho: Int64 = 103
    static let jeju: Int64 = 104
}

/// 시안 태그의 인원("3/4명").
private enum SampleMembers {
    static let max = 4
    static let gangneung = 3
    static let gyeongju = 4
    static let jeju = 1
    static let sokcho = 2
}
