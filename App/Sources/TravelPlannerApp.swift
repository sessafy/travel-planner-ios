//
//  TravelPlannerApp.swift
//  TravelPlanner
//

import DesignSystem
import OSLog
import SwiftUI

@main
struct TravelPlannerApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    private let container = AppContainer(configuration: .fromMainBundle())

    init() {
        // 첫 화면이 그려지기 전에 등록해야 `Font.custom`이 시스템 폰트로 대체되지 않는다.
        do {
            try FontRegistrar.registerBundledFonts()
        } catch {
            // 등록에 실패해도 시스템 폰트로 화면은 그려지므로 앱을 멈추지 않는다. 개발 중에는 바로 드러낸다.
            Self.logger.error("번들 폰트를 등록하지 못했습니다: \(String(describing: error), privacy: .public)")
            assertionFailure("번들 폰트를 등록하지 못했습니다: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            AppRootView(container: container, router: appDelegate.router)
                .theme(.standard)
                .onOpenURL { url in
                    // 카카오·네이버 로그인 콜백을 먼저 거른다. 나머지는 딥링크다.
                    guard !container.handleSocialLoginURL(url) else { return }
                    appDelegate.router.handle(url)
                }
        }
    }

    private static let logger: Logger = {
        guard let bundleIdentifier = Bundle.main.bundleIdentifier else {
            preconditionFailure("번들 ID 가 없습니다. 로그 subsystem 을 정할 수 없습니다.")
        }
        return Logger(subsystem: bundleIdentifier, category: LogCategory.fonts)
    }()
}

private enum LogCategory {
    static let fonts = "Fonts"
}
