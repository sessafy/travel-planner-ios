//
//  AppConfigTests.swift
//  DomainTests
//

import Domain
import Testing

@Suite("AppConfig")
struct AppConfigTests {
    @Test("내 빌드가 최소 빌드보다 낮을 때만 업데이트가 필요하다", arguments: [
        (11, true),
        (12, false),
        (13, false),
    ])
    func requiresUpdate_comparedToMinimumBuild_onlyWhenLower(build: Int, expected: Bool) {
        let config = AppConfig(isReviewLoginEnabled: false, minimumBuild: 12)

        #expect(config.requiresUpdate(build: build) == expected)
    }
}
