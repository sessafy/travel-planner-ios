//
//  AppContainer+Home.swift
//  TravelPlanner
//

import Home
import Navigation

extension AppContainer {
    /// Home 탭의 루트 화면.
    ///
    /// 서버 연동 전이라 샘플 상태를 넣는다. 여행 화면으로의 이동은 넘긴 `router` 로 push 한다.
    func makeHomeView(router: any Routing) -> HomeView {
        HomeView(state: .sample, router: router)
    }
}
