//
//  RootView.swift
//  TravelPlanner
//

import DesignSystem
import SwiftUI
import UIKit

/// 업데이트가 필요하지 않을 때 앱 전체를 그리는 화면(`AppRootView` 가 띄운다). 시작 단계(`AppRouter.phase`)에 따라 스플래시, 로그인 흐름, 탭을 바꿔 끼운다.
///
/// 탭마다 독립된 내비게이션 스택을 두고, 라우터가 띄운 모달 한 단계를 표시한다.
/// 탭 막대는 시스템 탭 막대를 숨기고 `AppTabBar` 를 탭 루트 화면 아래에 붙인다(`TabRootView`).
/// push 된 화면이 루트를 덮으므로 함께 가려지고, 키보드가 올라온 동안에는 뺀다.
/// 라우팅 상태는 모두 `AppRouter` 에 있고 여기서는 바인딩만 한다.
struct RootView: View {
    let container: AppContainer
    @Bindable var router: AppRouter

    /// 키보드가 올라와 있는지. 탭 막대는 안전 영역 인셋이라 키보드를 따라 올라오므로 그동안 숨긴다.
    /// 키보드가 올라온 동안 탭 막대를 빼 두면 시스템 탭 막대처럼 키보드 뒤에 가려진 것으로 보이고,
    /// 화면 콘텐츠도 키보드 높이만큼만 밀려 올라간다(탭 막대 높이가 더해지지 않는다).
    @State private var isKeyboardVisible = false

    var body: some View {
        ZStack {
            switch router.phase {
            case .splash:
                splash
                    .transition(.opacity)
            case .signedOut:
                authFlow
                    .transition(.opacity)
            case .signedIn:
                tabs
                    // 딥링크는 탭이 보인 뒤에 처리한다. 로그인 전에 온 링크는 `AppRouter` 가 보류했다가
                    // `markReady()` 에서 연다. 게이트(`DeepLinkGate`)는 지금 모두 허용한다.
                    .onAppear { router.markReady() }
                    .transition(.opacity)
            }
        }
        .animation(Motion.phase, value: router.phase)
        // 앱 수명 동안 세션 상태를 따른다. 스플래시는 최소 표시 시간, 앱 설정, 첫 상태(저장된 세션 여부)를 모두 기다린다.
        .task {
            await AppContainer.followSessionStatuses(
                container.authRepository.sessionStatuses(),
                session: router,
                notices: container.sessionNotices,
                waitForSplash: { [appConfigStore = container.appConfigStore] in
                    // 취소는 앱이 끝나거나 업데이트 화면으로 바뀌었다는 뜻이라 기다릴 이유가 없다.
                    async let minimum: Void? = try? Task.sleep(for: Timing.splashDuration)
                    // 업데이트가 필요하면 로그인·탭을 보이기 전에 막는다. 늦으면 먼저 넘어가고, 결과가 온 뒤 바뀐다.
                    await appConfigStore.waitUntilFinished { try? await Task.sleep(for: Timing.appConfigTimeout) }
                    _ = await minimum
                }
            )
        }
        // 내 정보 조회가 약관 미동의로 실패하면 탭을 내리고 로그인 화면 위의 재동의 화면으로 간다.
        .task {
            // 스트림이 하나뿐이라 다시 시작되지 않는 이 루트에서만 구독한다(`MemberRepositories.reagreementRequests`).
            await AppContainer.followTermsReagreementRequests(
                container.memberRepositories.reagreementRequests,
                session: router
            )
        }
        // 모달 바인딩은 단계 분기 바깥에 둔다. 로그인 화면 위에서 띄운 팝업(탈퇴 계정 차단)도 같은 자리에서 뜬다.
        // 단계가 바뀌면 `AppRouter` 가 모달을 비우므로 이전 단계의 시트가 새 단계 위에 남지 않는다.
        .sheet(item: $router[presented: .sheet]) { presented in
            modal(presented)
        }
        .fullScreenCover(item: $router[presented: .fullScreenCover]) { presented in
            modal(presented)
        }
        // 가운데 팝업은 시스템 모달이 아니라 이 화면 위에 덮는다. 딤을 누르면 닫힌다.
        .appPopup(item: $router[presented: .popup]) { presented in
            popup(presented)
        }
        // 라우터 팝업과 push 된 화면이 띄운 팝업을 모두 이 층에 그려 탭 바·내비게이션 바까지 덮는다.
        .appPopupHost()
        // 세션 안내도 단계 분기 바깥에 둔다. 만료로 탭 → 로그인 화면으로 넘어가는 전환 중에도 사라지지 않는다.
        // 만료 때 `AppRouter.signOut()` 이 모달을 먼저 비우므로 시트에 가리지 않는다.
        // 약관 재동의는 이 층이 아니라 단계 전환(`requireTermsReagreement()`)으로 보인다.
        .appToast(Bindable(container.sessionNotices).toast)
    }

    /// 언제 넘어갈지는 세션 상태 구독(`followSessionStatuses`)이 정한다.
    private var splash: some View {
        container.makeSplashView()
    }

    private var authFlow: some View {
        NavigationStack(path: $router.authPath) {
            container.makeLoginView(router: router.authRouter, session: router)
                .appDestinations(container, router: router.authRouter, session: router)
        }
    }

    private var tabs: some View {
        TabView(selection: $router.selectedTab) {
            ForEach(AppTab.allCases) { tab in
                TabRootView(tab: tab, container: container, router: router) {
                    if !isKeyboardVisible {
                        tabBar
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .toolbar(.hidden, for: .tabBar)
                .tag(tab)
            }
        }
        .animation(Motion.tabBar, value: isKeyboardVisible)
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            isKeyboardVisible = true
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            isKeyboardVisible = false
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
            container.makeView(for: presented.root, router: modalRouter, session: router)
                .appDestinations(container, router: modalRouter, session: router)
        }
        // 시트·전체 화면 모달은 루트 위에 뜨므로, 그 안에서 띄운 팝업은 모달 자신의 층에 그린다.
        .appPopupHost()
    }

    /// 팝업은 자기 스택이 없다. 안의 화면은 그 팝업에 묶인 라우터로 닫기만 한다.
    private func popup(_ presented: PresentedRoute) -> some View {
        container.makeView(
            for: presented.root,
            router: router.router(forPresented: presented.id),
            session: router
        )
    }

    private enum Timing {
        /// 스플래시 최소 표시 시간.
        static let splashDuration: Duration = .seconds(1)
        /// 스플래시에서 앱 설정을 기다리는 최대 시간.
        static let appConfigTimeout: Duration = .seconds(appConfigTimeoutSeconds)
        private static let appConfigTimeoutSeconds: TimeInterval = 3
    }

    private enum Motion {
        static let tabBarDuration: TimeInterval = 0.25
        static let tabBar = Animation.easeInOut(duration: tabBarDuration)
        static let phaseDuration: TimeInterval = 0.3
        static let phase = Animation.easeInOut(duration: phaseDuration)
    }
}
