//
//  AppTabBarItem.swift
//  DesignSystem
//

/// `AppTabBar`의 탭 항목 하나.
public struct AppTabBarItem<Value: Hashable>: Identifiable {
    public init(value: Value, title: String, icon: AppIcon) {
        self.value = value
        self.title = title
        self.icon = icon
    }

    public let value: Value
    public let title: String
    public let icon: AppIcon

    public var id: Value {
        value
    }
}
