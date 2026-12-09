//
//  TripEditFailure.swift
//  Trip
//

import Domain
import Foundation

/// 여행 수정 화면이 알림으로 보여 주는 실패.
///
/// 이미 시작한 여행은 기간을 다시 고를 수 없으므로 기간 오류(`invalidPeriod`) 문구 대신 잠금 안내를 보인다.
public enum TripEditFailure: Equatable, Sendable {
    /// 화면을 연 채 자정을 넘겨 이미 시작한 여행이 됐다. 저장 요청은 보내지 않았다.
    case started
    /// 저장 요청이 실패했거나, 보내기 전에 걸러졌다.
    case request(TripError)

    var message: String {
        switch self {
        case .started:
            String(localized: "이미 시작한 여행은 수정할 수 없어요", bundle: .module)
        case let .request(error):
            error.message
        }
    }
}
