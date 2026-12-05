//
//  RootView.swift
//  TravelPlanner
//

import DesignSystem
import SwiftUI

/// 앱의 최상위 화면. 로그인 전에는 로그인 화면을, 로그인 뒤에는 탭을 보여 준다.
///
/// 탭마다 독립된 내비게이션 스택을 두고, 라우터가 띄운 모달 한 단계를 표시한다.
/// 탭 막대는 시스템 탭 막대를 숨기고 `AppTabBar` 를 아래에 붙인다. push 된 화면에서는 숨긴다.
/// 라우팅 상태는 모두 `AppRouter` 에 있고 여기서는 바인딩만 한다.
struct RootView: View {
    let container: AppContainer
    @Bindable var router: AppRouter

    /// 인증이 붙기 전까지 메모리에만 둔다.
    @State private var isSignedIn = false

    var body: some View {
        if isSignedIn {
            tabs
                // 딥링크는 탭이 보인 뒤에 처리한다. 로그인 전에 온 링크는 `AppRouter` 가 보류했다가
                // `markReady()` 에서 연다. 게이트(`DeepLinkGate`)는 지금 모두 허용한다.
                .onAppear { router.markReady() }
        } else {
            container.makeLoginView { isSignedIn = true }
        }
    }

    private var tabs: some View {
        TabView(selection: $router.selectedTab) {
            ForEach(AppTab.allCases) { tab in
                TabRootView(tab: tab, container: container, router: router)
                    .toolbar(.hidden, for: .tabBar)
                    .tag(tab)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if router.isTabBarVisible {
                tabBar
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        // 탭 막대가 빠지며 줄어드는 안전 영역을 push 애니메이션과 함께 움직여 루트 화면 높이가 튀지 않게 한다.
        .animation(Motion.tabBar, value: router.isTabBarVisible)
        .sheet(item: $router[presented: .sheet]) { presented in
            modal(presented)
        }
        .fullScreenCover(item: $router[presented: .fullScreenCover]) { presented in
            modal(presented)
        }
    }

    private var tabBar: some View {
        AppTabBar(
            items: AppTab.allCases.map { AppTabBarItem(value: $0, title: $0.title, icon: $0.icon) },
            selection: $router.selectedTab,
            centerAction: AppTabBarAction(title: String(localized: "여행 만들기"), icon: .add) {
                router.startTripCreation()
            }
        )
    }

    /// 모달은 자기 스택을 가진다. 모달 안에서도 앱의 모든 Route 로 이동할 수 있다.
    /// 모달 안의 화면은 그 모달에 묶인 라우터를 받으므로 push 가 모달 뒤의 탭 스택이나 다음 모달로 가지 않는다.
    private func modal(_ presented: PresentedRoute) -> some View {
        let modalRouter = router.router(forPresented: presented.id)
        return NavigationStack(path: $router[presentedPath: presented.id]) {
            container.makeView(for: presented.root, router: modalRouter)
                .appDestinations(container, router: modalRouter)
        }
    }

    private enum Motion {
        static let tabBarDuration: TimeInterval = 0.25
        static let tabBar = Animation.easeInOut(duration: tabBarDuration)
    }
}
