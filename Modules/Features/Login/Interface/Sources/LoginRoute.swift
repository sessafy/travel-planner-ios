//
//  LoginRoute.swift
//  LoginInterface
//

import Navigation

/// Login 이 제공하는 화면 경로.
///
/// 로그인 화면 자체는 push 로 가는 화면이 아니라 `RootView`가 시작 단계로 바꿔 끼우는 루트라 경로가 없다.
/// 여기 있는 case 는 로그인 흐름(로그인 화면 위 스택·모달) 안에서 여는 화면이다.
public enum LoginRoute: Route {
    /// 로그인 뒤 push 하는 약관 동의. 가입인지 재동의인지에 따라 동의를 보낼 곳이 다르다.
    case termsAgreement(TermsAgreementPurpose)
    /// 탈퇴 처리된 계정으로 로그인했을 때 로그인 화면 가운데 띄우는 차단 팝업(`PresentationStyle.popup`).
    case withdrawnAccount
}
