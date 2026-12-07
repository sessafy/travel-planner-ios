//
//  AppContainer+Home.swift
//  TravelPlanner
//

import Foundation
import Home
import Navigation

extension AppContainer {
    /// Home 탭의 루트 화면.
    ///
    /// 서버 연동 전이라 샘플 상태를 넣는다. 여행 화면으로의 이동은 넘긴 `router` 로 push 한다.
    /// DEBUG 에서 `UITestLaunchArgument.sampleEmptyHome` 으로 실행하면 여행 없는 빈 상태 샘플을 넣는다.
    func makeHomeView(router: any Routing) -> HomeView {
        HomeView(state: Self.homeState(arguments: ProcessInfo.processInfo.arguments), router: router)
    }

    private static func homeState(arguments: [String]) -> HomeViewState {
        #if DEBUG
            if arguments.contains(UITestLaunchArgument.sampleEmptyHome) {
                return .emptySample
            }
        #endif
        return .sample
    }
}
