//
//  Project.swift
//  TravelPlannerManifests
//

import ProjectDescription
import ProjectDescriptionHelpers

let project = Project.feature(
    name: "Login",
    interfaceDependencies: [
        .module(.navigation),
    ],
    dependencies: [
        .module(.designSystem),
        // 약관 push·탈퇴 차단 시트를 `Routing` 으로 요청한다. Interface 가 이미 Navigation 에 의존하므로 새 방향이 아니다.
        .module(.navigation),
    ],
    hasResources: true,
    hasDemoApp: true,
    demoDependencies: [
        .module(.designSystem),
        .module(.navigation),
    ]
)
