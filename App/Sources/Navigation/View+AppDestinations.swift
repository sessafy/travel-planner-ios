//
//  View+AppDestinations.swift
//  TravelPlanner
//

import Navigation
import SwiftUI

extension View {
    /// 앱의 모든 Route → 화면 매핑. 스택 루트에 한 번만 붙인다.
    ///
    /// 스택 원소는 모두 `AppRoute` 이므로 등록은 하나다. 피처를 추가하면
    /// `AppContainer.makeView(for:router:session:)` 의 분기를 늘린다.
    ///
    /// - Parameters:
    ///   - router: 이 스택이 속한 문맥의 `Routing`. push 된 화면도 같은 문맥에서 이동한다.
    ///   - session: 로그인 완료·로그아웃처럼 시작 단계를 바꾸는 화면에 넘긴다.
    func appDestinations(
        _ container: AppContainer,
        router: any Routing,
        session: any SessionControlling
    ) -> some View {
        navigationDestination(for: AppRoute.self) { route in
            container.makeView(for: route, router: router, session: session)
        }
    }
}
