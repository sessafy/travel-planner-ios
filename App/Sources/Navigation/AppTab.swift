//
//  AppTab.swift
//  TravelPlanner
//

import DesignSystem
import Foundation

/// 앱의 최상위 탭. 탭을 추가하면 case 와 `TabRootView` 의 루트 화면을 함께 늘린다.
///
/// 탭 막대는 시스템 것이 아니라 `AppTabBar` 다. 가운데 "여행 만들기"는 탭이 아니라 동작이라 여기 없다.
enum AppTab: Hashable, CaseIterable, Identifiable {
    case home
    /// 자리표시자 탭. UI 스모크 테스트의 탭 전환 대상이다. 실제 화면이 생기면 교체한다.
    case my

    var id: Self {
        self
    }

    var title: String {
        switch self {
        case .home: String(localized: "홈")
        case .my: String(localized: "마이")
        }
    }

    var icon: AppIcon {
        switch self {
        case .home: .home
        case .my: .profile
        }
    }
}
