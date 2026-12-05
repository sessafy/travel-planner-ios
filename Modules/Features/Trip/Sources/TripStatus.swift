//
//  TripStatus.swift
//  Trip
//

import Foundation

/// 여행 진행 단계. 상세 헤더 태그에 보인다.
public enum TripStatus: Hashable, Sendable {
    /// 후보를 모으고 동행자 의견을 받는 중.
    case collectingOpinions
    /// 일정이 확정됨.
    case confirmed

    var title: String {
        switch self {
        case .collectingOpinions: String(localized: "의견 받는 중", bundle: .module)
        case .confirmed: String(localized: "확정", bundle: .module)
        }
    }
}
