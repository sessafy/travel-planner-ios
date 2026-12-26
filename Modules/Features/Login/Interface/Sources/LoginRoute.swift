//
//  LoginRoute.swift
//  LoginInterface
//

import Navigation

/// Login 이 제공하는 화면 경로.
///
/// 로그인 화면 자체는 push 로 가는 화면이 아니라 `RootView`가 시작 단계로 바꿔 끼우는 루트라 경로가 없다.
/// 여기 있는 case 는 로그인 흐름(로그인 화면 위 스택·모달) 안에서 여는 화면이다. `serviceTerms` 만 로그인 뒤에도 연다.
public enum LoginRoute: Route {
    /// 로그인 뒤 push 하는 약관 동의. 가입인지 재동의인지에 따라 동의를 보낼 곳이 다르다.
    case termsAgreement(TermsAgreementPurpose)
    /// 로그인 화면에서 push 하는 심사용 로그인. 앱스토어 심사자만 쓴다.
    case reviewLogin
    /// 탈퇴 처리된 계정으로 로그인했을 때 로그인 화면 가운데 띄우는 차단 팝업(`PresentationStyle.popup`).
    case withdrawnAccount
    /// 서비스 이용약관 본문 시트(`PresentationStyle.sheet`). 마이의 "약관 및 정책"이 연다.
    /// 약관 동의 화면의 "보기"와 같은 화면이며, 약관 목록을 불러와 서비스 이용약관의 주소를 연다.
    case serviceTerms
}
