//
//  TripCandidateDuplicateFinder.swift
//  Trip
//

import Foundation

/// 새로 추가하려는 장소명과 같은 이름의 후보를 찾는다(시안 9.1).
///
/// 명세 규칙: 장소명만 보고, 띄어쓰기·대소문자·특수문자를 무시한다. 주소는 보지 않는다.
/// 예: "강릉 중앙시장" 과 "강릉중앙시장!" 은 같다. 서버는 같은 이름을 막지 않는다.
enum TripCandidateDuplicateFinder {
    /// 같은 이름의 첫 후보. 이름이 비었거나(정규화한 결과가 비어도) 같은 이름이 없으면 `nil`.
    static func match(name: String, in candidates: [TripCandidate]) -> TripCandidate? {
        let target = normalized(name)
        guard !target.isEmpty else { return nil }
        return candidates.first { normalized($0.name) == target }
    }

    /// 소문자로 바꾸고 글자(한글 포함)·숫자 밖의 모든 것(공백·문장부호·기호)을 지운다.
    static func normalized(_ name: String) -> String {
        let kept = CharacterSet.letters.union(.decimalDigits)
        let scalars = name.lowercased().unicodeScalars.filter { kept.contains($0) }
        return String(String.UnicodeScalarView(scalars))
    }
}
