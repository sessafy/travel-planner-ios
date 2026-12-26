//
//  TravelPlannerReviewLoginUITests.swift
//  TravelPlannerUITests
//

import XCTest

/// 앱 설정이 켰을 때만 심사용 로그인 버튼이 보이고, 로그인하면 홈으로 가는지 본다. 세부 분기는 유닛 테스트가 맡는다.
@MainActor
final class TravelPlannerReviewLoginUITests: XCTestCase {
    private var app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = Language.korean + [UITestLaunchArgument.skipOnboarding]
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testReviewLoginEnabled_signsInToHome() {
        app.launchArguments.append(UITestLaunchArgument.reviewLoginEnabled)
        app.launch()

        let reviewLogin = app.buttons[ReviewLoginLabel.open]
        XCTAssertTrue(reviewLogin.waitForExistence(timeout: Timeout.element))
        reviewLogin.tap()

        let loginID = app.textFields[ReviewLoginLabel.loginID]
        XCTAssertTrue(loginID.waitForExistence(timeout: Timeout.element))
        loginID.tap()
        loginID.typeText(ReviewLoginInput.loginID)
        let password = app.secureTextFields[ReviewLoginLabel.password]
        password.tap()
        password.typeText(ReviewLoginInput.password)
        app.buttons[ReviewLoginLabel.submit].tap()

        XCTAssertTrue(app.buttons[Label.newTrip].waitForExistence(timeout: Timeout.element))
    }

    func testReviewLoginDisabled_hidesButton() {
        app.launch()

        XCTAssertTrue(app.buttons[Label.appleSignIn].waitForExistence(timeout: Timeout.element))
        XCTAssertFalse(app.buttons[ReviewLoginLabel.open].exists)
    }
}

private enum ReviewLoginLabel {
    static let open = "심사용 로그인"
    static let loginID = "아이디"
    static let password = "비밀번호"
    static let submit = "로그인"
}

private enum ReviewLoginInput {
    static let loginID = "ui-test-id"
    static let password = "ui-test-pw"
}
