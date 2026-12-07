//
//  TripCandidatePickerRule.swift
//  Trip
//

/// 후보 선택 시트(5.1)의 행 표시 규칙.
enum TripCandidatePickerRule {
    /// 그날 일정에 이미 있는 후보인지. 이미 있으면 고를 수 없다.
    ///
    /// 샘플의 후보와 일정 장소는 식별자 체계가 달라 이름으로 맞춘다. 서버 연동 때 후보 id 로 바꾼다.
    static func isScheduled(_ candidate: TripCandidate, in day: TripScheduleDay?) -> Bool {
        day?.places.contains { $0.name == candidate.name } ?? false
    }

    /// 행에 보일 반응 수. 별로가 좋아요보다 많을 때만 별로를, 그 밖에는 좋아요를 보인다.
    static func shownReaction(for candidate: TripCandidate) -> (reaction: TripReaction, count: Int) {
        candidate.dislikeCount > candidate.likeCount
            ? (.dislike, candidate.dislikeCount)
            : (.like, candidate.likeCount)
    }
}
