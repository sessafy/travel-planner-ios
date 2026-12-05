//
//  DesignSystemDemoApp.swift
//  DesignSystemDemo
//
//  카탈로그만 띄우는 데모 앱 진입점.
//

import DesignSystem
import SwiftUI

@main
struct DesignSystemDemoApp: App {
    init() {
        do {
            try FontRegistrar.registerBundledFonts()
        } catch {
            // 데모는 시스템 폰트로라도 카탈로그를 보여 준다. 개발 중에는 바로 드러낸다.
            assertionFailure("번들 폰트를 등록하지 못했습니다: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            DesignSystemCatalog()
                .theme(.standard)
        }
    }
}
