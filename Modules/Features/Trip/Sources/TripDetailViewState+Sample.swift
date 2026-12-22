//
//  TripDetailViewState+Sample.swift
//  Trip
//

import Domain
import Foundation
import TripInterface

/// 시안(노드 86:1338, 86:1388)과 같은 값. 데모·프리뷰·테스트에만 쓴다.
/// 상세 화면 자체는 서버 값(`TripDetailViewState+Domain`)을 그린다.
public extension TripDetailViewState {
    /// 식별자로 고르는 샘플.
    ///
    /// 홈의 "확정된 여행" 행(`confirmedSampleID`)은 확정 상태를, 그 밖의 식별자는 의견 받는 중 상태를 돌려준다.
    /// 확정 상태를 서버 없이 앱에서 열어 보기 위한 분기다(계획 D10).
    /// 데모의 1인 샘플(`soloSampleID`)은 동행자가 혼자인 상태를 돌려준다.
    static func sample(for id: TripID) -> TripDetailViewState {
        switch id {
        case confirmedSampleID: .confirmedSample
        case soloSampleID: .soloSample
        default: .sample
        }
    }

    /// 홈 샘플의 확정된 여행 식별자(`HomeViewState+Sample`)와 같은 값이다.
    /// Home 은 Trip 구현을 import 하지 못하므로 값만 맞춘다.
    static let confirmedSampleID = TripID(SampleValue.confirmedTripID)

    /// 확정된 일정(시안 86:1987). 제목·후보는 `sample` 과 같고 상태와 일정만 다르다.
    static let confirmedSample = TripDetailViewState(
        id: confirmedSampleID,
        title: sample.title,
        regionSummary: sample.regionSummary,
        region: sample.region,
        dateRange: sample.dateRange,
        status: .confirmed,
        periodSummary: sample.periodSummary,
        candidates: sample.candidates,
        scheduleDays: sample.scheduleDays.map { day in
            guard day.id == SampleValue.secondDay else { return day }
            return TripScheduleDay(
                id: day.id,
                title: day.title,
                dateText: day.dateText,
                places: day.places + [
                    TripSchedulePlace(
                        id: SampleScheduleItem.jumunjin,
                        name: String(localized: "주문진 수산시장", bundle: .module),
                        address: String(localized: "강원 강릉시 주문진읍", bundle: .module)
                    ),
                ]
            )
        },
        members: sample.members,
        capacity: sample.capacity,
        isPlanner: sample.isPlanner
    )

    static let soloSampleID = TripID(SampleValue.soloTripID)

    /// 동행자가 나 혼자인 여행. 확정할 수 없다는 시트를 데모에서 보기 위한 값이다.
    static let soloSample = TripDetailViewState(
        id: soloSampleID,
        title: sample.title,
        regionSummary: sample.regionSummary,
        region: sample.region,
        dateRange: sample.dateRange,
        status: sample.status,
        periodSummary: String(localized: "2026.12.27 (일) - 12.29 (화) · 1/4명", bundle: .module),
        candidates: sample.candidates,
        scheduleDays: sample.scheduleDays,
        members: Array(sample.members.prefix(1)),
        capacity: sample.capacity,
        isPlanner: sample.isPlanner
    )

    static let sample = TripDetailViewState(
        id: TripID(SampleValue.tripID),
        title: String(localized: "강릉 바다 보러 가자", bundle: .module),
        regionSummary: String(localized: "강원 강릉 · 2박 3일", bundle: .module),
        region: String(localized: "강원 강릉", bundle: .module),
        dateRange: String(localized: "12.27 - 12.29", bundle: .module),
        status: .collectingOpinions,
        periodSummary: String(localized: "2026.12.27 (일) - 12.29 (화) · 3/4명", bundle: .module),
        candidates: [
            TripCandidate(
                id: SampleCandidate.anmok,
                name: SamplePlace.anmok,
                scheduledDays: [1],
                address: SampleAddress.changhae,
                proposer: SampleMember.cloud,
                memo: String(localized: "일출 보고 커피 한 잔", bundle: .module),
                likeCount: SampleValue.anmokLikes,
                dislikeCount: 0,
                myReaction: .like,
                reactionGroup: .allLike,
                memberReactions: ["cloud": .like, "sunset": .like, "sea": .like]
            ),
            TripCandidate(
                id: SampleCandidate.gyeongpo,
                name: SamplePlace.gyeongpo,
                scheduledDays: [1],
                address: SampleAddress.gangmun,
                proposer: SampleMember.sunset,
                memo: nil,
                likeCount: 1,
                dislikeCount: 1,
                myReaction: .dislike,
                reactionGroup: .split,
                memberReactions: ["cloud": .like, "sunset": .dislike]
            ),
            TripCandidate(
                id: SampleCandidate.jungang,
                name: SamplePlace.jungang,
                scheduledDays: [1],
                address: SampleAddress.geumseong,
                proposer: SampleMember.sea,
                memo: nil,
                likeCount: 0,
                dislikeCount: SampleValue.jungangDislikes,
                myReaction: nil,
                reactionGroup: .mostlyDislike
            ),
            TripCandidate(
                id: SampleCandidate.ojukheon,
                name: String(localized: "오죽헌", bundle: .module),
                scheduledDays: [SampleValue.secondDay],
                address: String(localized: "강원 강릉시 율곡로", bundle: .module),
                proposer: SampleMember.sunset,
                memo: nil,
                likeCount: SampleValue.ojukheonLikes,
                dislikeCount: 0,
                myReaction: nil,
                reactionGroup: .majority
            ),
            TripCandidate(
                id: SampleCandidate.jumunjin,
                name: String(localized: "주문진 수산시장", bundle: .module),
                scheduledDays: [SampleValue.secondDay],
                address: String(localized: "강원 강릉시 주문진읍", bundle: .module),
                proposer: SampleMember.sea,
                memo: String(localized: "점심은 여기서 회", bundle: .module),
                likeCount: 1,
                dislikeCount: 0,
                myReaction: nil,
                reactionGroup: nil
            ),
        ],
        scheduleDays: [
            TripScheduleDay(
                id: 1,
                title: String(localized: "첫째 날", bundle: .module),
                dateText: String(localized: "12.27", bundle: .module),
                places: [
                    TripSchedulePlace(
                        id: SampleScheduleItem.anmok,
                        name: SamplePlace.anmok,
                        address: SampleAddress.changhae
                    ),
                    TripSchedulePlace(
                        id: SampleScheduleItem.jungang,
                        name: SamplePlace.jungang,
                        address: SampleAddress.geumseong
                    ),
                    TripSchedulePlace(
                        id: SampleScheduleItem.gyeongpo,
                        name: SamplePlace.gyeongpo,
                        address: SampleAddress.gangmun
                    ),
                ]
            ),
            TripScheduleDay(
                id: SampleValue.secondDay,
                title: String(localized: "둘째 날", bundle: .module),
                dateText: String(localized: "12.28", bundle: .module),
                places: [
                    TripSchedulePlace(
                        id: SampleScheduleItem.ojukheon,
                        name: String(localized: "오죽헌", bundle: .module),
                        address: String(localized: "강원 강릉시 율곡로", bundle: .module)
                    ),
                ]
            ),
            TripScheduleDay(
                id: SampleValue.thirdDay,
                title: String(localized: "셋째 날", bundle: .module),
                dateText: String(localized: "12.29", bundle: .module),
                places: []
            ),
        ],
        members: [
            TripMember(id: "cloud", nickname: SampleMember.cloud, hasResponded: true, avatar: .color(.purple)),
            TripMember(id: "sunset", nickname: SampleMember.sunset, hasResponded: true, avatar: .character(.sun)),
            TripMember(id: "sea", nickname: SampleMember.sea, hasResponded: false, avatar: .color(.yellow)),
        ],
        capacity: SampleValue.capacity,
        isPlanner: true
    )
}

private enum SampleValue {
    static let tripID: Int64 = 101
    static let confirmedTripID: Int64 = 102
    static let soloTripID: Int64 = 103
    static let secondDay = 2
    static let thirdDay = 3
    static let anmokLikes = 3
    static let jungangDislikes = 2
    static let ojukheonLikes = 2
    static let capacity = 4
}

private enum SampleMember {
    static let cloud = String(localized: "여행가는구름", bundle: .module)
    static let sunset = String(localized: "노을구름", bundle: .module)
    static let sea = String(localized: "바다구름", bundle: .module)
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

/// 샘플 후보 식별자. 서버 id 와 겹치지 않게 1000 대를 쓴다.
private enum SampleCandidate {
    static let anmok = PlaceCandidateID(Raw.anmok)
    static let gyeongpo = PlaceCandidateID(Raw.gyeongpo)
    static let jungang = PlaceCandidateID(Raw.jungang)
    static let ojukheon = PlaceCandidateID(Raw.ojukheon)
    static let jumunjin = PlaceCandidateID(Raw.jumunjin)

    private enum Raw {
        static let anmok: Int64 = 1001
        static let gyeongpo: Int64 = 1002
        static let jungang: Int64 = 1003
        static let ojukheon: Int64 = 1004
        static let jumunjin: Int64 = 1005
    }
}

/// 샘플 일정 항목 식별자. 후보와 같은 이유로 2000 대를 쓴다.
private enum SampleScheduleItem {
    static let anmok = ScheduleItemID(Raw.anmok)
    static let jungang = ScheduleItemID(Raw.jungang)
    static let gyeongpo = ScheduleItemID(Raw.gyeongpo)
    static let ojukheon = ScheduleItemID(Raw.ojukheon)
    static let jumunjin = ScheduleItemID(Raw.jumunjin)

    private enum Raw {
        static let anmok: Int64 = 2001
        static let jungang: Int64 = 2002
        static let gyeongpo: Int64 = 2003
        static let ojukheon: Int64 = 2004
        static let jumunjin: Int64 = 2005
    }
}
