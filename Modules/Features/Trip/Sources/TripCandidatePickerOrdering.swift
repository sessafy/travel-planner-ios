//
//  TripCandidatePickerOrdering.swift
//  Trip
//

/// 후보 선택 시트(5.1)의 "반응 좋은 순" 정렬.
///
/// 좋아요가 많은 순, 같으면 별로가 적은 순, 그것도 같으면 원래 순서(추가한 순)를 지킨다.
enum TripCandidatePickerOrdering {
    static func sorted(_ candidates: [TripCandidate]) -> [TripCandidate] {
        candidates.enumerated()
            .sorted { lhs, rhs in
                if lhs.element.likeCount != rhs.element.likeCount {
                    return lhs.element.likeCount > rhs.element.likeCount
                }
                if lhs.element.dislikeCount != rhs.element.dislikeCount {
                    return lhs.element.dislikeCount < rhs.element.dislikeCount
                }
                return lhs.offset < rhs.offset
            }
            .map(\.element)
    }
}
