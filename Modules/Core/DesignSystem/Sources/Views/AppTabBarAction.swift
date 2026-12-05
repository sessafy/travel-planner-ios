//
//  AppTabBarAction.swift
//  DesignSystem
//

/// `AppTabBar` 가운데에 튀어나온 원형 버튼.
///
/// 탭이 아니라 액션이다. 눌러도 선택된 탭은 바뀌지 않는다.
public struct AppTabBarAction {
    public init(title: String, icon: AppIcon, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.action = action
    }

    public let title: String
    public let icon: AppIcon
    public let action: () -> Void
}
