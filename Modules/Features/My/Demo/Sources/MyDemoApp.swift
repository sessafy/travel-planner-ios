//
//  MyDemoApp.swift
//  MyDemo
//
//  My 만 띄우는 데모 앱. 샘플 상태를 주입한다. 로그아웃·탈퇴는 알림으로 알린다.
//  앱의 RootView 가 하는 일(스택 생성, Route → 화면 매핑)을 My 범위에서만 흉내 낸다.
//

import DesignSystem
import My
import MyInterface
import Navigation
import SwiftUI

@main
struct MyDemoApp: App {
    init() {
        do {
            try FontRegistrar.registerBundledFonts()
        } catch {
            // 데모는 시스템 폰트로라도 화면을 보여 준다. 개발 중에는 바로 드러낸다.
            assertionFailure("번들 폰트를 등록하지 못했습니다: \(error)")
        }
    }

    @State private var router = Router()
    @State private var didSignOut = false

    var body: some Scene {
        WindowGroup {
            NavigationStack(path: $router.path) {
                MyView(state: .sample, router: router) { didSignOut = true }
                    .navigationDestination(for: MyRoute.self) { route in
                        screen(for: route)
                    }
            }
            .alert("로그인 화면으로 돌아갑니다", isPresented: $didSignOut) {}
            .theme(.standard)
        }
    }

    /// 앱의 `AppContainer+My` 와 같은 매핑.
    @ViewBuilder
    private func screen(for route: MyRoute) -> some View {
        switch route {
        case .profileEdit:
            MyProfileEditView(state: .sample, router: router)
        case .withdraw:
            MyWithdrawView(state: .sample) { didSignOut = true }
        }
    }
}
