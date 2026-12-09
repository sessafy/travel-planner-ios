//
//  TripCreateFailure.swift
//  Trip
//

import Domain
import Foundation

/// 여행 만들기 화면이 알림으로 보여 주는 실패. 지역 읽기와 만들기를 다른 제목으로 알린다.
public enum TripCreateFailure: Equatable, Sendable {
    /// 지역 선택지를 읽지 못했다. 시·도 메뉴의 다시 불러오기로 다시 시도한다.
    case regions(TripError)
    /// 여행을 만들지 못했다.
    case creation(TripError)

    var title: String {
        switch self {
        case .regions:
            String(localized: "지역을 불러오지 못했어요", bundle: .module)
        case .creation:
            String(localized: "여행을 만들지 못했어요", bundle: .module)
        }
    }

    var message: String {
        switch self {
        case let .regions(error), let .creation(error):
            error.message
        }
    }
}
