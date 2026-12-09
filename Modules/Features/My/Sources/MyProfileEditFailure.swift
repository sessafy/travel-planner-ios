//
//  MyProfileEditFailure.swift
//  My
//

import Foundation

/// 프로필 변경에서 알림으로 보여 줄 실패. 닉네임 중복은 알림이 아니라 닉네임 칸에 보인다.
public enum MyProfileEditFailure: Equatable, Sendable {
    /// 서버가 닉네임이나 아이콘을 받지 않았다(400). 값을 바꿔야 한다.
    case invalidProfile
    /// 연결 실패 등. 다시 시도하면 된다.
    case retryable

    var title: String {
        String(localized: "저장하지 못했어요", bundle: .module)
    }

    var message: String {
        switch self {
        case .invalidProfile:
            String(localized: "이 닉네임이나 아이콘은 쓸 수 없어요. 다른 값으로 바꿔주세요.", bundle: .module)
        case .retryable:
            String(localized: "잠시 후 다시 시도해주세요.", bundle: .module)
        }
    }
}
