//
//  AppConfigurationBuildNumberTests.swift
//  TravelPlannerTests
//

import Testing
@testable import TravelPlanner

@Suite("AppConfiguration 빌드 번호")
struct AppConfigurationBuildNumberTests {
    @Test("정수만 빌드 번호로 읽는다", arguments: [
        ("12", 12),
        ("1.2", nil),
        ("", nil),
        (nil, nil),
    ] as [(String?, Int?)])
    func buildNumber_fromValue_parsesOnlyInteger(value: String?, expected: Int?) {
        #expect(AppConfiguration.buildNumber(from: value) == expected)
    }

    @Test("앱스토어 주소는 이 앱의 페이지다")
    func appStoreURL_pointsToApp() {
        #expect(AppConfiguration.appStoreURL.absoluteString == "https://apps.apple.com/app/id6848683770")
    }
}
