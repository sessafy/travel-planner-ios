//
//  AppContainer+Navigation.swift
//  TravelPlanner
//

import Navigation
import SwiftUI

extension AppContainer {
    /// `AppRoute` 를 화면으로 바꾼다. 탭 스택이든 모달이든 여기를 거쳐 피처별 `makeView(for:)` 로 위임한다.
    ///
    /// - Parameters:
    ///   - router: 이 화면이 놓일 문맥(탭·모달·로그인 흐름)의 `Routing`. 화면의 뷰모델이 이동을 요청해야 하면
    ///     이 값을 넘긴다. 다른 문맥의 라우터를 넘기면 push 가 엉뚱한 스택에 쌓인다.
    ///   - session: 시작 단계를 바꾸는 화면(약관 동의, 로그아웃, 탈퇴)에 클로저로 넘긴다.
    @ViewBuilder
    func makeView(for route: AppRoute, router: any Routing, session: any SessionControlling) -> some View {
        switch route {
        case let .login(route):
            makeView(for: route, router: router, session: session)
        case let .my(route):
            makeView(for: route, router: router, session: session)
        case let .trip(route):
            makeView(for: route, router: router)
        }
    }
}
