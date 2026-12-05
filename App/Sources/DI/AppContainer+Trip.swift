//
//  AppContainer+Trip.swift
//  TravelPlanner
//

import Navigation
import SwiftUI
import Trip
import TripInterface

extension AppContainer {
    /// `TripRoute` 를 화면으로 바꾼다. 어느 탭의 스택에서 push 되든 여기를 거친다.
    ///
    /// 서버 연동 전이라 상세는 식별자와 관계없이 샘플 상태를 보여 준다.
    @ViewBuilder
    func makeView(for route: TripRoute) -> some View {
        switch route {
        case .create:
            // 2단계(동행자 초대) 화면은 아직 없다. "다음 단계로"는 동작하지 않는다.
            TripCreateView(state: .sample) {}
        case .detail:
            TripDetailView(state: .sample)
        }
    }
}
