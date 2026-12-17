//
//  TabRootView.swift
//  TravelPlanner
//

import SwiftUI

/// 탭 하나의 내비게이션 스택.
///
/// 스택은 `AppRouter` 가 탭별로 가지므로 탭을 오가도 각 탭의 경로가 유지된다.
/// 어느 탭에서든 앱의 모든 Route 로 이동할 수 있도록 `appDestinations` 를 붙인다.
///
/// 탭 막대(`tabBar`)는 스택 안쪽, 루트 화면 아래에 `safeAreaInset` 으로 붙인다.
/// 스택이나 `TabView` 바깥에서 붙이면 줄어든 안전 영역이 UIKit 으로 담긴 스택 안 화면까지 전해지지 않는다.
/// 그러면 루트의 스크롤 뷰가 탭 막대 밑까지 이어져 마지막 항목이 가려지고,
/// 내용이 화면보다 조금만 길면 스크롤할 거리가 없어 손을 떼면 제자리로 튕긴다.
/// 루트에 붙어 있으므로 push 된 화면이 루트와 함께 탭 막대를 덮는다(따로 숨기지 않는다).
struct TabRootView<TabBar: View>: View {
    let tab: AppTab
    let container: AppContainer
    @Bindable var router: AppRouter
    @ViewBuilder let tabBar: TabBar

    var body: some View {
        NavigationStack(path: $router[path: tab]) {
            root
                .safeAreaInset(edge: .bottom, spacing: 0) { tabBar }
                .appDestinations(container, router: router.router(for: tab), session: router)
        }
    }

    @ViewBuilder
    private var root: some View {
        switch tab {
        case .home:
            container.makeHomeView(router: router.router(for: tab))
        case .my:
            container.makeMyView(router: router.router(for: tab), session: router)
                .accessibilityIdentifier(UITestLaunchArgument.myRootIdentifier)
        }
    }
}
