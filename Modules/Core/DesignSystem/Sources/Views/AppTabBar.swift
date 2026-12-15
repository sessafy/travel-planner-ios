//
//  AppTabBar.swift
//  DesignSystem
//

import SwiftUI

/// 가운데에 둥근 액션 버튼이 튀어나온 하단 탭바.
///
/// 시스템 탭바로는 가운데 버튼을 재현할 수 없어 직접 그린다. `TabView`의 시스템 탭바를 숨기고
/// `safeAreaInset(edge: .bottom)`으로 붙인다. 배경은 홈 인디케이터 영역까지 이어진다.
/// 항목은 앞 절반과 뒤 절반으로 나뉘어 가운데 버튼 양옆에 놓인다.
public struct AppTabBar<Value: Hashable>: View {
    public init(
        items: [AppTabBarItem<Value>],
        selection: Binding<Value>,
        centerAction: AppTabBarAction
    ) {
        self.items = items
        _selection = selection
        self.centerAction = centerAction
    }

    public let items: [AppTabBarItem<Value>]
    @Binding public var selection: Value
    public let centerAction: AppTabBarAction

    @Environment(\.theme) private var theme

    public var body: some View {
        let splitIndex = items.count / TabBarLayout.sideCount

        HStack(alignment: .top, spacing: 0) {
            ForEach(items.prefix(splitIndex)) { item in
                tabButton(item)
            }
            centerButton
            ForEach(items.suffix(from: splitIndex)) { item in
                tabButton(item)
            }
        }
        .padding(.top, TabBarLayout.topPadding)
        .frame(minHeight: TabBarLayout.contentHeight, alignment: .top)
        // 구분선을 배경에 그려야 위로 튀어나온 가운데 원이 선을 덮는다.
        .background(alignment: .top) {
            ZStack(alignment: .top) {
                theme.colors.surface
                    .ignoresSafeArea(edges: .bottom)
                Rectangle()
                    .fill(theme.colors.separator)
                    .frame(height: theme.metrics.border.regular)
            }
        }
    }

    private func tabButton(_ item: AppTabBarItem<Value>) -> some View {
        let isSelected = item.value == selection
        let color = isSelected ? theme.colors.textPrimary : theme.colors.textSecondary

        return Button {
            selection = item.value
        } label: {
            VStack(spacing: TabBarLayout.labelSpacing) {
                Image(item.icon)
                    .appIcon(\.lg, weight: .regular)
                    .accessibilityHidden(true)
                Text(item.title)
                    .appText(isSelected ? \.microStrong : \.micro)
            }
            .foregroundStyle(color)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    private var centerButton: some View {
        Button(action: centerAction.action) {
            VStack(spacing: TabBarLayout.labelSpacing) {
                Image(centerAction.icon)
                    .appIcon(\.md, weight: .medium)
                    .foregroundStyle(theme.colors.onAccent)
                    .frame(width: TabBarLayout.centerDiameter, height: TabBarLayout.centerDiameter)
                    .background(theme.colors.accent, in: Circle())
                    .accessibilityHidden(true)
                Text(centerAction.title)
                    .appText(\.microStrong, color: \.textPrimary)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // 원이 탭바 위로 튀어나오게 올린다. offset 은 그리는 자리만 옮기고 레이아웃 높이는 남겨
        // 탭바가 그만큼 높아지므로, 음수 여백으로 높이에서도 뺀다. 터치 영역도 함께 올라간다.
        .padding(.top, -TabBarLayout.centerLift)
    }
}

/// 제네릭 타입 안에는 정적 저장 프로퍼티를 둘 수 없어 파일 범위에 둔다.
private enum TabBarLayout {
    /// 구분선부터 아이콘 위까지.
    static let topPadding: CGFloat = 9
    /// 홈 인디케이터 영역을 뺀 탭바 높이. 시안 82 = 48 + 34(홈 인디케이터).
    static let contentHeight: CGFloat = 48
    static let labelSpacing: CGFloat = 3
    static let centerDiameter: CGFloat = 48
    /// 가운데 원 위가 구분선보다 위로 튀어나온 높이.
    static let centerOverhang: CGFloat = 13
    /// 가운데 열을 올리는 양. 열이 `topPadding` 만큼 내려와 있으므로 그만큼 더 올린다.
    static let centerLift: CGFloat = centerOverhang + topPadding
    /// 가운데 버튼 양옆. 항목을 이 수로 나눠 앞뒤에 놓는다.
    static let sideCount = 2
}
