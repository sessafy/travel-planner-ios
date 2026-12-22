//
//  Project.swift
//  TravelPlannerManifests
//

import ProjectDescription
import ProjectDescriptionHelpers

let project = Project.feature(
    name: "My",
    interfaceDependencies: [
        .module(.navigation),
    ],
    dependencies: [
        .module(.designSystem),
        // 내 정보·프로필 Repository, 탈퇴용 인증 Repository 와 소셜 자격 증명 프로토콜. SDK 는 App 의 어댑터만 안다.
        .module(.domain),
        // "약관 및 정책"은 Login 의 서비스 이용약관 시트를 Route 로만 연다. Login 구현은 import 하지 않는다.
        .module(.featureInterface("Login")),
        .module(.navigation),
    ],
    testDependencies: [
        .module(.designSystem), // 프로필 → `AppAvatar` 대응 테스트
        .module(.domain),
        .testing(.domain), // ViewModel 테스트의 SpyMemberRepository·SpyAuthRepository·StubSocialCredentialProvider
    ],
    hasResources: true,
    hasDemoApp: true,
    demoDependencies: [
        .module(.designSystem),
        .module(.domain),
        .module(.navigation),
        .testing(.domain), // 데모의 스텁 회원·인증
    ],
    // 테스트는 ViewModel 만 다루고 `MyRoute` 를 import 하지 않는다.
    interfaceUsers: [.implementation, .demo]
)
