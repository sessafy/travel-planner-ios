//
//  TripNameRule.swift
//  Trip
//

import Foundation

/// 여행 이름 규칙. 서버 명세(`title` 0~15자)와 같다. 만들기·수정이 함께 쓴다.
enum TripNameRule {
    static let maximumLength = 15

    /// 이름 칸 라벨 줄의 글자 수. "11/15".
    static func counter(for name: String) -> String {
        String(localized: "\(name.count)/\(maximumLength)", bundle: .module)
    }
}
