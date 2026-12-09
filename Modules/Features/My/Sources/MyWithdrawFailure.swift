//
//  MyWithdrawFailure.swift
//  My
//

import Foundation

/// 회원 탈퇴에서 알림으로 보여 줄 실패. 세션은 그대로라 다시 시도할 수 있다.
public enum MyWithdrawFailure: Equatable, Sendable {
    /// 내 정보·네이버 재로그인·서버 탈퇴 중 하나가 실패했다.
    case retryable

    var title: String {
        String(localized: "탈퇴하지 못했어요", bundle: .module)
    }

    var message: String {
        String(localized: "잠시 후 다시 시도해주세요.", bundle: .module)
    }
}
