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
        // 로그인·가입·약관 Repository 와 소셜 자격 증명 프로토콜. SDK 는 App 의 어댑터만 안다.
        .module(.domain),
        // 약관 push·탈퇴 차단 팝업을 `Routing` 으로 요청한다. Interface 가 이미 Navigation 에 의존하므로 새 방향이 아니다.
        .module(.navigation),
    ],
    testDependencies: [
        .module(.domain),
        .testing(.domain), // ViewModel 테스트의 StubAuthRepository·StubTermsRepository·StubSocialCredentialProvider
    ],
    hasResources: true,
    hasDemoApp: true,
    demoDependencies: [
        .module(.designSystem),
        .module(.domain),
        .module(.navigation),
        .testing(.domain), // 데모의 스텁 인증
    ]
)
