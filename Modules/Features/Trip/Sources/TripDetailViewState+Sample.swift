//
//  TripDetailViewState+Sample.swift
//  Trip
//

import Foundation
import TripInterface

/// 시안(노드 86:1338, 86:1388)과 같은 값. 데모·프리뷰와 서버 연동 전 화면 확인에 쓴다.
public extension TripDetailViewState {
    static let sample = TripDetailViewState(
        id: TripID(SampleValue.tripID),
        title: String(localized: "강릉 바다 보러 가자", bundle: .module),
        regionSummary: String(localized: "강원 강릉 · 2박 3일", bundle: .module),
        status: .collectingOpinions,
        periodSummary: String(localized: "2026.12.27 (일) - 12.29 (화) · 3/4명", bundle: .module),
        candidates: [
            TripCandidate(
                id: "anmok",
                name: SamplePlace.anmok,
                dayNumber: 1,
                address: SampleAddress.changhae,
                proposer: String(localized: "여행가는구름", bundle: .module),
                memo: String(localized: "일출 보고 커피 한 잔", bundle: .module),
                likeCount: SampleValue.anmokLikes,
                dislikeCount: 0,
                myReaction: .like
            ),
            TripCandidate(
                id: "gyeongpo",
                name: SamplePlace.gyeongpo,
                dayNumber: 1,
                address: SampleAddress.gangmun,
                proposer: String(localized: "노을구름", bundle: .module),
                memo: nil,
                likeCount: 1,
                dislikeCount: 1,
                myReaction: .dislike
            ),
            TripCandidate(
                id: "jungang",
                name: SamplePlace.jungang,
                dayNumber: 1,
                address: SampleAddress.geumseong,
                proposer: String(localized: "바다구름", bundle: .module),
                memo: nil,
                likeCount: 0,
                dislikeCount: SampleValue.jungangDislikes,
                myReaction: nil
            ),
            TripCandidate(
                id: "ojukheon",
                name: String(localized: "오죽헌", bundle: .module),
                dayNumber: SampleValue.secondDay,
                address: String(localized: "강원 강릉시 율곡로", bundle: .module),
                proposer: String(localized: "노을구름", bundle: .module),
                memo: nil,
                likeCount: SampleValue.ojukheonLikes,
                dislikeCount: 0,
                myReaction: nil
            ),
            TripCandidate(
                id: "jumunjin",
                name: String(localized: "주문진 수산시장", bundle: .module),
                dayNumber: SampleValue.secondDay,
                address: String(localized: "강원 강릉시 주문진읍", bundle: .module),
                proposer: String(localized: "바다구름", bundle: .module),
                memo: String(localized: "점심은 여기서 회", bundle: .module),
                likeCount: 1,
                dislikeCount: 0,
                myReaction: nil
            ),
        ],
        scheduleDays: [
            TripScheduleDay(
                id: "day1",
                title: String(localized: "첫째 날", bundle: .module),
                dateText: String(localized: "12.27", bundle: .module),
                places: [
                    TripSchedulePlace(id: "anmok", name: SamplePlace.anmok, address: SampleAddress.changhae),
                    TripSchedulePlace(id: "jungang", name: SamplePlace.jungang, address: SampleAddress.geumseong),
                    TripSchedulePlace(id: "gyeongpo", name: SamplePlace.gyeongpo, address: SampleAddress.gangmun),
                ]
            ),
            TripScheduleDay(
                id: "day2",
                title: String(localized: "둘째 날", bundle: .module),
                dateText: String(localized: "12.28", bundle: .module),
                places: [
                    TripSchedulePlace(
                        id: "ojukheon",
                        name: String(localized: "오죽헌", bundle: .module),
                        address: String(localized: "강원 강릉시 율곡로", bundle: .module)
                    ),
                ]
            ),
            TripScheduleDay(
                id: "day3",
                title: String(localized: "셋째 날", bundle: .module),
                dateText: String(localized: "12.29", bundle: .module),
                places: []
            ),
        ]
    )
}

private enum SampleValue {
    static let tripID = "gangneung-sea"
    static let secondDay = 2
    static let anmokLikes = 3
    static let jungangDislikes = 2
    static let ojukheonLikes = 2
}

private enum SamplePlace {
    static let anmok = String(localized: "안목해변 카페거리", bundle: .module)
    static let gyeongpo = String(localized: "경포해변", bundle: .module)
    static let jungang = String(localized: "강릉 중앙시장", bundle: .module)
}

private enum SampleAddress {
    static let changhae = String(localized: "강원 강릉시 창해로", bundle: .module)
    static let gangmun = String(localized: "강원 강릉시 강문동", bundle: .module)
    static let geumseong = String(localized: "강원 강릉시 금성로", bundle: .module)
}
