//
//  ReviewLoginFailure.swift
//  Login
//

import Foundation

/// 심사용 로그인 화면이 알림으로 보여 주는 실패.
public enum ReviewLoginFailure: Equatable, Sendable {
    /// 아이디나 비밀번호가 틀렸거나 심사 기간이 아니다.
    case rejected
    /// 다시 시도하면 된다.
    case retryable

    var title: String {
        String(localized: "로그인하지 못했어요", bundle: .module)
    }

    var message: String {
        switch self {
        case .rejected:
            String(localized: "아이디나 비밀번호를 확인해주세요.", bundle: .module)
        case .retryable:
            String(localized: "잠시 후 다시 시도해주세요.", bundle: .module)
        }
    }
}
