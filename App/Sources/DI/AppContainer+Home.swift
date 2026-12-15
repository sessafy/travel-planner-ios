//
//  AppContainer+Home.swift
//  TravelPlanner
//

import Home
import Navigation

extension AppContainer {
    /// Home 탭의 루트 화면. 내 여행 목록과 닉네임을 저장소에서 읽는다.
    ///
    /// 여행 화면으로의 이동은 넘긴 `router` 로 push 한다. 앱바 프로필 버튼은 `onProfile` 을 부른다(마이 탭 전환은 `TabRootView` 가 잇는다). UI 테스트(스텁 인증)에서는 `tripRepository` 가
    /// 스텁이라 `UITestLaunchArgument.sampleEmptyHome` 이면 빈 목록이 온다(`makeUITestAuth(arguments:)`).
    func makeHomeView(router: any Routing, onProfile: @escaping @MainActor () -> Void) -> HomeView {
        HomeView(
            viewModel: HomeViewModel(tripRepository: tripRepository, memberRepository: memberRepositories.signaling),
            router: router,
            onProfile: onProfile
        )
    }
}
