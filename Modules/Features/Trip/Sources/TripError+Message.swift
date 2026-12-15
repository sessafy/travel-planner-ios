//
//  TripError+Message.swift
//  Trip
//

import Domain
import Foundation

/// 여행 화면들이 실패 알림에 쓰는 문구.
extension TripError {
    var message: String {
        switch self {
        case .notFound:
            String(localized: "여행을 찾을 수 없어요. 삭제됐거나 더 이상 참여하지 않는 여행이에요.", bundle: .module)
        case .notPlanner:
            String(localized: "여행을 만든 사람만 할 수 있어요.", bundle: .module)
        case .plannerCannotLeave:
            String(localized: "여행을 만든 사람은 나갈 수 없어요. 여행을 삭제해주세요.", bundle: .module)
        case .alreadyConfirmed:
            String(localized: "확정된 여행은 수정할 수 없어요. 확정을 취소한 뒤 다시 시도해주세요.", bundle: .module)
        case .invalidPeriod:
            String(localized: "여행 기간을 다시 확인해주세요. 오늘 이후로, 최대 99일까지 정할 수 있어요.", bundle: .module)
        case .regionNotFound:
            String(localized: "선택한 지역을 찾을 수 없어요. 지역을 다시 골라주세요.", bundle: .module)
        case .candidateNotFound:
            String(localized: "이미 삭제된 후보예요.", bundle: .module)
        case .invalidInput:
            String(localized: "입력한 내용을 다시 확인해주세요.", bundle: .module)
        case .scheduleEmpty:
            String(localized: "일정에 장소를 하나 이상 넣어야 확정할 수 있어요.", bundle: .module)
        case .notEnoughMembers:
            String(localized: "동행자가 한 명 이상 있어야 확정할 수 있어요.", bundle: .module)
        case .notConfirmed:
            String(localized: "이미 확정이 취소된 여행이에요.", bundle: .module)
        case .invalidScheduleDay:
            String(localized: "여행 기간에 없는 날이에요. 기간이 바뀌었는지 확인해주세요.", bundle: .module)
        case .scheduleOrderMismatch:
            String(localized: "일정이 바뀌어 다시 불러왔어요. 다시 옮겨 주세요.", bundle: .module)
        case .scheduleItemNotFound:
            String(localized: "이미 일정에서 빠진 장소예요.", bundle: .module)
        case .unavailable:
            String(localized: "잠시 후 다시 시도해주세요.", bundle: .module)
        }
    }
}
