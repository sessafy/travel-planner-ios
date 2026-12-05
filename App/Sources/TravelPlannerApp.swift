//
//  TravelPlannerApp.swift
//  TravelPlanner
//

import DesignSystem
import SwiftUI

@main
struct TravelPlannerApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    private let container = AppContainer(configuration: .fromMainBundle())

    var body: some Scene {
        WindowGroup {
            RootView(container: container, router: appDelegate.router)
                .theme(.standard)
                .onOpenURL { appDelegate.router.handle($0) }
        }
    }
}
