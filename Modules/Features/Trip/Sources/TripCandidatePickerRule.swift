//
//  TripCandidatePickerRule.swift
//  Trip
//

/// 후보 선택 시트(5.1)의 행 표시 규칙.
enum TripCandidatePickerRule {
    /// 그날(DAY 번호) 일정에 이미 있는 후보인지. 이미 있으면 고를 수 없다.
    ///
    /// 서버가 후보마다 들어간 DAY 를 주므로(`scheduledDays`) 일정과 맞춰 보지 않는다(결정 S5).
    static func isScheduled(_ candidate: TripCandidate, onDay day: Int) -> Bool {
        candidate.scheduledDays.contains(day)
    }

    /// 행에 보일 반응 수. 별로가 좋아요보다 많을 때만 별로를, 그 밖에는 좋아요를 보인다.
    static func shownReaction(for candidate: TripCandidate) -> (reaction: TripReaction, count: Int) {
        candidate.dislikeCount > candidate.likeCount
            ? (.dislike, candidate.dislikeCount)
            : (.like, candidate.likeCount)
    }
}
