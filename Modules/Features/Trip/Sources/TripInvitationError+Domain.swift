//
//  TripInvitationError+Domain.swift
//  Trip
//

import Domain

extension TripInvitationError {
    /// 도메인 실패를 화면 오류로 바꾼다.
    init(_ error: InvitationError) {
        switch error {
        case .notFound:
            self = .invalidLink
        case .tripDeleted:
            self = .tripDeleted
        case .tripFull:
            self = .full
        case .unavailable:
            self = .network
        }
    }
}
