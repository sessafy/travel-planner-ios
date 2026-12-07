//
//  Project.swift
//  TravelPlannerManifests
//

import ProjectDescription
import ProjectDescriptionHelpers

let project = Project.feature(
    name: "Trip",
    interfaceDependencies: [
        .module(.navigation),
    ],
    dependencies: [
        .module(.designSystem),
        // 시트·완료 화면을 `Routing` 으로 띄운다. Interface 가 이미 Navigation 에 의존하므로 새 방향이 아니다.
        .module(.navigation),
    ],
    hasResources: true,
    hasDemoApp: true,
    demoDependencies: [
        .module(.designSystem),
        .module(.navigation),
    ]
)
