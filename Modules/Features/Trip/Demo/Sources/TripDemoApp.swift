//
//  TripDemoApp.swift
//  TripDemo
//
//  Trip 화면만 띄우는 데모 앱. 첫 화면에서 여행 만들기와 여행 상세로 간다.
//  앱의 RootView 가 하는 일(스택 생성, Route → 화면 매핑, 라우터 모달 표시)을 Trip 범위에서만 흉내 낸다.
//

import DesignSystem
import Navigation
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

    @State private var router = Router()

    var body: some Scene {
        WindowGroup {
            NavigationStack(path: $router.path) {
                List {
                    Button("여행 만들기") { router.push(TripRoute.create) }
                    Button("여행 상세") { router.push(TripRoute.detail(id: TripDetailViewState.sample.id)) }
                    Button("확정된 여행 상세") {
                        router.push(TripRoute.detail(id: TripDetailViewState.confirmedSampleID))
                    }
                    Button("1인 여행 상세") {
                        router.push(TripRoute.detail(id: TripDetailViewState.soloSampleID))
                    }
                }
                .navigationTitle("Trip Demo")
                .navigationDestination(for: TripRoute.self) { route in
                    screen(for: route)
                }
            }
            .sheet(item: modal(.sheet)) { modal in
                NavigationStack { screen(for: modal.route) }
            }
            .fullScreenCover(item: modal(.fullScreenCover)) { modal in
                NavigationStack { screen(for: modal.route) }
            }
            .theme(.standard)
        }
    }

    /// 앱의 `AppContainer+Trip` 과 같은 매핑. 데모에는 탭·모달 문맥이 하나뿐이라 라우터도 하나다.
    @ViewBuilder
    private func screen(for route: TripRoute) -> some View {
        switch route {
        case .create:
            TripCreateView(state: .sample, router: router)
        case let .detail(id):
            TripDetailView(state: .sample(for: id), router: router)
        case let .invite(id, isNewlyCreated):
            TripInviteView(state: .sample(for: id), isNewlyCreated: isNewlyCreated, router: router)
        case let .addCandidate(tripID):
            TripCandidateAddSheet(state: .sample(for: tripID), router: router)
        case let .duplicateCandidate(tripID, candidateID):
            TripCandidateDuplicateSheet(state: .sample(for: tripID), candidateID: candidateID, router: router)
        case let .deleteCandidate(tripID, candidateID):
            TripCandidateDeleteSheet(state: .sample(for: tripID), candidateID: candidateID, router: router)
        case .cancelConfirmation:
            TripCancelConfirmationSheet(router: router)
        case let .pickCandidates(tripID, dayID):
            TripCandidatePickerSheet(state: .sample(for: tripID), dayID: dayID, router: router)
        case let .confirmSchedule(id):
            TripConfirmSheet(state: .sample(for: id), router: router)
        case let .confirmUnavailable(id):
            TripConfirmUnavailableSheet(tripID: id, router: router)
        case let .confirmed(id):
            TripConfirmedView(state: .sample(for: id), invite: .sample(for: id), router: router)
        }
    }

    /// `Router.presented` 를 해당 표시 방식의 `item` 바인딩으로 바꾼다. 닫히면 라우터에 알린다.
    private func modal(_ style: PresentationStyle) -> Binding<DemoModal?> {
        Binding {
            guard let presented = router.presented, presented.style == style,
                  let route = presented.route.base as? TripRoute
            else { return nil }
            return DemoModal(route: route)
        } set: { newValue in
            if newValue == nil, router.presented?.style == style {
                router.dismiss()
            }
        }
    }
}

/// 라우터가 띄운 모달 하나. Route 가 같으면 같은 모달로 본다.
private struct DemoModal: Identifiable {
    let route: TripRoute

    var id: TripRoute {
        route
    }
}
