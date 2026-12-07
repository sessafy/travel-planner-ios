//
//  AppContainer+My.swift
//  TravelPlanner
//

import My
import MyInterface
import Navigation
import SwiftUI

extension AppContainer {
    /// 마이 탭의 루트 화면.
    ///
    /// 서버 연동 전이라 샘플 상태를 넣는다. "로그아웃"은 확인 없이 로그인 화면으로 돌아간다(`session.signOut()`).
    func makeMyView(router: any Routing, session: any SessionControlling) -> MyView {
        MyView(state: .sample, router: router) { session.signOut() }
    }

    /// `MyRoute` 를 화면으로 바꾼다.
    ///
    /// - Parameters:
    ///   - router: 이 화면이 놓일 문맥의 `Routing`.
    ///   - session: 탈퇴하면 로그인 화면으로 돌아간다.
    @ViewBuilder
    func makeView(for route: MyRoute, router: any Routing, session: any SessionControlling) -> some View {
        switch route {
        case .profileEdit:
            MyProfileEditView(state: .sample, router: router)
        case .withdraw:
            // 탈퇴 호출은 서버 연동 때 붙인다. 지금은 로그아웃과 같이 로그인 화면으로 돌아간다.
            MyWithdrawView(state: .sample) { session.signOut() }
        }
    }
}
