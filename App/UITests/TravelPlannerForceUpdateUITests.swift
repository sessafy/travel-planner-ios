//
//  TravelPlannerForceUpdateUITests.swift
//  TravelPlannerUITests
//

import XCTest

/// 최소 빌드보다 낮은 앱을 켜면 강제 업데이트 화면만 보이는지 본다. 빌드 비교는 유닛 테스트가 맡는다.
@MainActor
final class TravelPlannerForceUpdateUITests: XCTestCase {
    private var app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = Language.korean + [
            UITestLaunchArgument.skipOnboarding,
            UITestLaunchArgument.updateRequired,
        ]
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testUpdateRequired_showsUpdateScreenWithoutClose() {
        app.launch()

        XCTAssertTrue(app.buttons[ForceUpdateLabel.update].waitForExistence(timeout: Timeout.element))
        XCTAssertTrue(app.buttons[Label.appleSignIn].waitForNonExistence(timeout: Timeout.element))
        XCTAssertFalse(app.buttons[ForceUpdateLabel.close].exists)
    }

    /// 딥링크로 켜도 업데이트 화면을 지나칠 수 없다.
    func testDeepLink_whenUpdateRequired_keepsUpdateScreen() throws {
        app.launch()
        let scheme = try XCTUnwrap(
            Bundle(for: Self.self).object(forInfoDictionaryKey: ForceUpdateLink.schemeKey) as? String
        )
        try app.open(XCTUnwrap(URL(string: "\(scheme)://\(ForceUpdateLink.path)")))

        XCTAssertTrue(app.buttons[ForceUpdateLabel.update].waitForExistence(timeout: Timeout.element))
        XCTAssertTrue(app.buttons[Label.appleSignIn].waitForNonExistence(timeout: Timeout.element))
    }
}

private enum ForceUpdateLabel {
    static let update = "업데이트하기"
    static let close = "닫기"
}

private enum ForceUpdateLink {
    static let schemeKey = "APP_URL_SCHEME"
    static let path = "home/trips/101"
}
