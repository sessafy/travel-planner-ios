//
//  LoginRoute.swift
//  LoginInterface
//

import Navigation

/// Login 이 제공하는 화면 경로.
///
/// 로그인은 push 로 가는 화면이 아니라 `RootView`가 로그인 여부로 바꿔 끼우는 루트라 경로가 없다.
/// 약관·회원가입처럼 로그인 흐름 안에서 push 할 화면이 생기면 case 를 더한다.
/// 피처 템플릿이 Interface 타깃을 항상 만들므로 빈 타입으로 남긴다.
public enum LoginRoute: Route {}
