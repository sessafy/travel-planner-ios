//
//  LoginFailure.swift
//  Login
//

/// 로그인 화면이 알림으로 보여 주는 실패. 사용자가 취소한 경우는 여기 오지 않는다.
public enum LoginFailure: Equatable, Sendable {
    /// 이 로그인 방법의 앱 키가 비어 있다. 개발 중 설정 누락이다.
    case notConfigured
    /// 소셜 로그인이나 서버 로그인이 실패했다. 다시 시도하면 된다.
    case retryable

    var title: String {
        String(localized: "로그인하지 못했어요", bundle: .module)
    }

    var message: String {
        switch self {
        case .notConfigured:
            String(localized: "이 로그인 방법은 아직 준비 중이에요. 다른 방법으로 시작해주세요.", bundle: .module)
        case .retryable:
            String(localized: "잠시 후 다시 시도해주세요.", bundle: .module)
        }
    }
}
