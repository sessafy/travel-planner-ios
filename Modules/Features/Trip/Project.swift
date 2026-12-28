//
//  Project.swift
//  TravelPlannerManifests
//

import ProjectDescription
import ProjectDescriptionHelpers

let project = Project.feature(
    name: "Trip",
    interfaceDependencies: [
        // `TripID` 가 Domain 타입이다. Route 와 Domain 엔티티가 같은 식별자를 쓴다.
        .module(.domain),
        .module(.navigation),
    ],
    dependencies: [
        .module(.designSystem),
        // 여행 저장소와 엔티티, `TripID`.
        .module(.domain),
        // 시트·완료 화면을 `Routing` 으로 띄운다. Interface 가 이미 Navigation 에 의존하므로 새 방향이 아니다.
        .module(.navigation),
    ],
    testDependencies: [
        .module(.designSystem), // 프로필 → `AppAvatar` 대응 테스트
        .module(.domain),
        .module(.navigation), // 팝업 높이 테스트의 라우터
        .testing(.domain), // ViewModel 테스트의 StubTripRepository
    ],
    hasResources: true,
    hasDemoApp: true,
    demoDependencies: [
        .module(.designSystem),
        .module(.domain),
        .module(.navigation),
        .testing(.domain), // 데모의 스텁 저장소
    ]
)
