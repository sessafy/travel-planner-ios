//
//  Project.swift
//  TravelPlannerManifests
//
//  Created by 김영훈 on 9/15/26.
//

import ProjectDescription
import ProjectDescriptionHelpers

let project = Project.feature(
    name: "Home",
    interfaceDependencies: [
        .module(.navigation),
    ],
    dependencies: [
        .module(.designSystem),
        .module(.navigation),
        // 여행 화면으로 가려면 Trip 의 "구현"이 아니라 Interface 의 Route 만 참조한다.
        // 덕분에 Home <-> Trip 순환이 생기지 않고, Trip 구현이 바뀌어도 Home 은 재빌드되지 않는다.
        .module(.featureInterface("Trip")),
    ],
    testDependencies: [
        .module(.featureInterface("Trip")),
    ],
    hasResources: true,
    hasDemoApp: true,
    demoDependencies: [
        .module(.designSystem),
        .module(.navigation),
        .module(.featureInterface("Trip")),
    ]
)
