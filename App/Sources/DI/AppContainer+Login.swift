//
//  AppContainer+Login.swift
//  TravelPlanner
//

import Login

extension AppContainer {
    /// 로그인 화면. 어느 버튼을 누르든 `onSignIn` 을 부른다.
    ///
    /// 실제 인증은 아직 없다. 로그인 상태는 메모리에만 있어 앱을 다시 켜면 로그인 화면부터 시작한다.
    func makeLoginView(onSignIn: @escaping () -> Void) -> LoginView {
        LoginView { _ in onSignIn() }
    }
}
