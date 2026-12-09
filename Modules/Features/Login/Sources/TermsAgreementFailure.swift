//
//  TermsAgreementFailure.swift
//  Login
//

/// 약관 화면이 알림으로 보여 주는 실패.
public enum TermsAgreementFailure: Equatable, Sendable {
    /// 지금은 처리하지 못했다. 그대로 다시 누르면 된다.
    case retryable
    /// 가입용 임시 토큰이 만료됐다. 로그인부터 다시 한다.
    case signupExpired
    /// 이미 가입이 끝난 계정이다. 로그인부터 다시 하면 바로 들어간다.
    case alreadySignedUp

    /// 확인을 누르면 로그인 화면으로 돌아가야 하는지.
    var restartsSignIn: Bool {
        switch self {
        case .retryable: false
        case .signupExpired, .alreadySignedUp: true
        }
    }

    var title: String {
        switch self {
        case .retryable:
            String(localized: "동의를 저장하지 못했어요", bundle: .module)
        case .signupExpired:
            String(localized: "가입 시간이 지났어요", bundle: .module)
        case .alreadySignedUp:
            String(localized: "이미 가입된 계정이에요", bundle: .module)
        }
    }

    var message: String {
        switch self {
        case .retryable:
            String(localized: "잠시 후 다시 시도해주세요.", bundle: .module)
        case .signupExpired, .alreadySignedUp:
            String(localized: "로그인부터 다시 진행해주세요.", bundle: .module)
        }
    }
}
