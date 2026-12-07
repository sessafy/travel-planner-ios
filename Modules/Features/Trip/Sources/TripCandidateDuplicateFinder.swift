//
//  TripCandidateDuplicateFinder.swift
//  Trip
//

import Foundation

/// 새로 추가하려는 장소명과 같은 이름의 후보를 찾는다(시안 9.1).
///
/// 앞뒤 공백을 자르고 대소문자를 무시해 비교한다. 서버가 중복 판정을 맡게 되면 그 결과로 바꾼다.
enum TripCandidateDuplicateFinder {
    /// 같은 이름의 첫 후보. 이름이 비었거나 같은 이름이 없으면 `nil`.
    static func match(name: String, in candidates: [TripCandidate]) -> TripCandidate? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return candidates.first { candidate in
            candidate.name
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .compare(trimmed, options: .caseInsensitive) == .orderedSame
        }
    }
}
