//
//  TripCreateViewState+Sample.swift
//  Trip
//

import Foundation

/// 시안(노드 86:1301)과 같은 값. 데모·프리뷰에 쓴다.
public extension TripCreateViewState {
    static let sample = TripCreateViewState(
        name: String(localized: "강릉 바다 보러 가자", bundle: .module),
        province: String(localized: "강원", bundle: .module),
        city: String(localized: "강릉", bundle: .module),
        startDateText: String(localized: "12.27 (일)", bundle: .module),
        endDateText: String(localized: "12.29 (화)", bundle: .module),
        durationText: String(localized: "2박 3일", bundle: .module)
    )
}
