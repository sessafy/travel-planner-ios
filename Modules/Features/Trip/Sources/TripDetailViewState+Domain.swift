//
//  TripDetailViewState+Domain.swift
//  Trip
//

import Domain
import Foundation

extension TripDetailViewState {
    /// 서버의 여행 상세·후보·반응 현황·일정으로 표시 값을 만든다.
    ///
    /// 후보의 반응 묶음과 멤버별 응답 여부는 반응 현황에서 id 로 맞춘다. 현황에 없는 멤버는 응답하지 않은 것으로,
    /// 현황에 없는 후보는 묶음 없음으로 본다. 현황이 `nil` 이면(후보를 그리지 않는 화면) 둘 다 그렇다.
    /// 일정이 `nil` 이면(일정을 그리지 않거나 읽지 못한 화면) 날이 하나도 없다.
    init(
        detail: TripDetail,
        candidates: [PlaceCandidate],
        status: ReactionStatus?,
        schedule: TripSchedule?,
        calendar: Calendar
    ) {
        let duration = TripDateText.duration(from: detail.startDate, to: detail.endDate, calendar: calendar)
        let period = TripDateText.period(from: detail.startDate, to: detail.endDate, calendar: calendar)
        let headcount = String(
            localized: "\(detail.participants.count)/\(detail.maxMemberCount)명",
            bundle: .module
        )
        self.init(
            id: detail.id,
            title: detail.title,
            regionSummary: String(localized: "\(detail.region.fullName) · \(duration)", bundle: .module),
            region: detail.region.fullName,
            dateRange: TripDateText.range(from: detail.startDate, to: detail.endDate),
            status: TripStatus(detail.phase),
            periodSummary: String(localized: "\(period) · \(headcount)", bundle: .module),
            candidates: Self.candidates(candidates, status: status),
            scheduleDays: (schedule?.days ?? []).map(TripScheduleDay.init),
            members: Self.members(detail.participants, status: status),
            capacity: detail.maxMemberCount,
            isPlanner: detail.myRole == .planner
        )
    }
}

private extension TripDetailViewState {
    static func candidates(_ candidates: [PlaceCandidate], status: ReactionStatus?) -> [TripCandidate] {
        let summaries = (status?.candidates ?? []).reduce(into: [PlaceCandidateID: CandidateReactionSummary]()) {
            $0[$1.candidateID] = $1
        }
        return candidates.map { candidate in
            let summary = summaries[candidate.id]
            return TripCandidate(
                candidate,
                group: summary.flatMap { TripReactionCategory(group: $0.group) },
                memberReactions: summary?.memberReactions ?? []
            )
        }
    }

    static func members(_ participants: [TripParticipant], status: ReactionStatus?) -> [TripMember] {
        let responded = Set((status?.members ?? []).filter(\.hasResponded).map(\.memberID))
        return participants.map {
            TripMember(
                id: String($0.memberID),
                nickname: $0.nickname,
                hasResponded: responded.contains($0.memberID),
                avatarColor: TripAvatarColor(serverLabel: $0.profile.color)
            )
        }
    }
}

extension TripStatus {
    init(_ phase: TripPhase) {
        switch phase {
        case .collecting:
            self = .collectingOpinions
        case .confirmed:
            self = .confirmed
        }
    }
}
