//
//  TripCompanionSummary.swift
//  Trip
//

import Foundation

/// 동행자가 보는 확정 일정(7.5) 헤더의 문구.
enum TripCompanionSummary {
    /// "계획자 여행가는구름 · 3/4명".
    static func headerText(plannerNickname: String, memberCount: Int, capacity: Int) -> String {
        String(localized: "계획자 \(plannerNickname) · \(memberCount)/\(capacity)명", bundle: .module)
    }
}
