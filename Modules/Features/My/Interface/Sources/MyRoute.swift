//
//  MyRoute.swift
//  MyInterface
//

import Navigation

/// My 가 제공하는 화면들.
///
/// 마이 탭 루트(`MyView`)는 탭이 바로 그리므로 경로가 없다. 여기 있는 case 는 마이에서 push 하는 화면이다.
/// 값을 실제 화면으로 바꾸는 것은 App 이다.
public enum MyRoute: Route {
    /// 아바타·닉네임 변경.
    case profileEdit
    /// 회원 탈퇴 안내와 확인.
    case withdraw
}
