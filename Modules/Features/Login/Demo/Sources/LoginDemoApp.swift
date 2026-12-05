//
//  LoginDemoApp.swift
//  LoginDemo
//
//  로그인 화면만 띄우는 데모 앱. 버튼을 누르면 고른 선택지를 알림으로 보여 준다.
//

import DesignSystem
import Login
import SwiftUI

@main
struct LoginDemoApp: App {
    @State private var selected: LoginOption?

    init() {
        do {
            try FontRegistrar.registerBundledFonts()
        } catch {
            // 데모는 시스템 폰트로라도 화면을 보여 준다. 개발 중에는 바로 드러낸다.
            assertionFailure("번들 폰트를 등록하지 못했습니다: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            LoginView { selected = $0 }
                .theme(.standard)
                .alert(
                    "선택: \(selected.map { "\($0)" } ?? "")",
                    isPresented: Binding(
                        get: { selected != nil },
                        set: {
                            if !$0 {
                                selected = nil
                            }
                        }
                    )
                ) {}
        }
    }
}
