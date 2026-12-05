//
//  TripDemoApp.swift
//  TripDemo
//
//  Trip 화면만 띄우는 데모 앱. 첫 화면에서 여행 만들기와 여행 상세로 간다.
//  앱의 RootView 가 하는 일(스택 생성, Route → 화면 매핑)을 Trip 범위에서만 흉내 낸다.
//

import DesignSystem
import SwiftUI
import Trip
import TripInterface

@main
struct TripDemoApp: App {
    init() {
        do {
            try FontRegistrar.registerBundledFonts()
        } catch {
            // 데모는 시스템 폰트로라도 화면을 보여 준다. 개발 중에는 바로 드러낸다.
            assertionFailure("번들 폰트를 등록하지 못했습니다: \(error)")
        }
    }

    @State private var path: [TripRoute] = []

    var body: some Scene {
        WindowGroup {
            NavigationStack(path: $path) {
                List {
                    Button("여행 만들기") { path.append(.create) }
                    Button("여행 상세") { path.append(.detail(id: TripDetailViewState.sample.id)) }
                }
                .navigationTitle("Trip Demo")
                .navigationDestination(for: TripRoute.self) { route in
                    switch route {
                    case .create:
                        TripCreateView(state: .sample) {
                            path.append(.detail(id: TripDetailViewState.sample.id))
                        }
                    case .detail:
                        TripDetailView(state: .sample)
                    }
                }
            }
            .theme(.standard)
        }
    }
}
