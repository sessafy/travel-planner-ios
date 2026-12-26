//
//  AppRootView.swift
//  TravelPlanner
//

import Login
import SwiftUI

/// 창의 첫 화면. 앱 설정을 받고, 업데이트가 필요하면 앱 전체를 강제 업데이트 화면으로 바꾼다.
///
/// `RootView` 위에 덮지 않고 통째로 바꿔 끼운다. 탭·로그인 화면과 그 위의 시트·팝업이 모두 사라지고,
/// 딥링크나 푸시가 `AppRouter` 를 바꿔도 그릴 화면이 없어 우회할 수 없다. 앱을 다시 켜기 전에는 돌아오지 않는다.
struct AppRootView: View {
    let container: AppContainer
    let router: AppRouter

    var body: some View {
        ZStack {
            if container.appConfigStore.isUpdateRequired {
                ForceUpdateView(appStoreURL: AppConfiguration.appStoreURL)
                    .transition(.opacity)
            } else {
                RootView(container: container, router: router)
                    .transition(.opacity)
            }
        }
        .animation(Motion.update, value: container.appConfigStore.isUpdateRequired)
        .onAppear { container.appConfigStore.start() }
    }

    private enum Motion {
        static let updateDuration: TimeInterval = 0.3
        static let update = Animation.easeInOut(duration: updateDuration)
    }
}
