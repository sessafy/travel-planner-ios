//
//  TripInvitationError.swift
//  Trip
//

import Foundation

/// 초대 링크로 참여할 수 없는 이유(공통 오류 9.x).
///
/// 인원 초과(`full`)는 Figma「디자인 최종」39_9.1, 삭제된 여행(`tripDeleted`)은 40_9.2 문구다.
/// 나머지 둘은 시안이 없어 임시 문구다.
public enum TripInvitationError: Error, Hashable, Sendable, CaseIterable {
    /// 정원이 찼다.
    case full
    /// 형식은 맞지만 해당하는 초대가 없다.
    case invalidLink
    /// 계획자가 여행을 지웠다.
    case tripDeleted
    /// 초대를 조회하지 못했다.
    case network

    var title: String {
        switch self {
        case .full: String(localized: "참여 인원이 다 찼어요", bundle: .module)
        case .invalidLink: String(localized: "유효하지 않은 초대 링크예요", bundle: .module)
        case .tripDeleted: String(localized: "삭제된 여행이에요", bundle: .module)
        case .network: String(localized: "연결이 원활하지 않아요", bundle: .module)
        }
    }

    var message: String {
        switch self {
        case .full: String(localized: "한 여행에는 계획자를 포함해\n최대 4명까지 참여할 수 있어요", bundle: .module)
        case .invalidLink: String(localized: "링크가 맞는지 계획자에게 확인해주세요", bundle: .module)
        case .tripDeleted: String(localized: "계획자가 여행을 삭제해서 더 이상 볼 수 없어요.", bundle: .module)
        case .network: String(localized: "네트워크 상태를 확인하고 다시 시도해주세요", bundle: .module)
        }
    }
}
