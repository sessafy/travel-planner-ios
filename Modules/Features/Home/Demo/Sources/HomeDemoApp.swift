//
//  HomeDemoApp.swift
//  HomeDemo
//
//  Home 만 띄우는 데모 앱. 스텁 저장소로 ViewModel 을 만든다. 오른쪽 위 토글로 빈 목록과 바꿔 본다.
//  토글은 스텁의 목록 결과를 바꾸고 변경 알림을 보내, 홈이 다시 읽게 한다.
//  앱의 RootView 가 하는 일(스택 생성, Route → 화면 매핑)을 Home 범위에서만 흉내 낸다.
//  Trip 구현은 연결하지 않으므로 push 된 Route 는 이름만 보여 준다.
//

import DesignSystem
import Domain
import DomainTesting
import Home
import Navigation
import SwiftUI
import TripInterface

@main
struct HomeDemoApp: App {
    init() {
        do {
            try FontRegistrar.registerBundledFonts()
        } catch {
            // 데모는 시스템 폰트로라도 화면을 보여 준다. 개발 중에는 바로 드러낸다.
            assertionFailure("번들 폰트를 등록하지 못했습니다: \(error)")
        }
    }

    @State private var router = Router()
    @State private var isEmpty = false
    private let tripRepository = StubTripRepository()

    var body: some Scene {
        WindowGroup {
            NavigationStack(path: $router.path) {
                HomeView(
                    viewModel: HomeViewModel(tripRepository: tripRepository, memberRepository: StubMemberRepository()),
                    router: router,
                    // 데모에는 탭이 없다.
                    onProfile: {}
                )
                .navigationDestination(for: TripRoute.self) { route in
                    Text(String(describing: route))
                }
                .overlay(alignment: .topTrailing) {
                    Toggle("빈 상태", isOn: $isEmpty)
                        .labelsHidden()
                        .padding()
                }
                .onChange(of: isEmpty) { _, isEmpty in
                    Task {
                        await tripRepository.setFetchMyTripsResult(.success(isEmpty ? [] : TripSummary.fixtures))
                        await tripRepository.send(.updated(TripID(TripFixtureValue.trip)))
                    }
                }
            }
            .theme(.standard)
        }
    }
}
