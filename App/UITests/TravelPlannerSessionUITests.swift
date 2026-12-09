//
//  TravelPlannerSessionUITests.swift
//  TravelPlannerUITests
//

import XCTest

/// 실행 인자가 테스트마다 달라 `TravelPlannerSmokeUITests` 와 나눈 세션 흐름 테스트.
///
/// 시작 흐름과 탈퇴 계정 차단 시트는 스플래시 → 로그인을 그대로 지난다.
/// 로그아웃·홈 빈 상태는 `skipOnboarding` 으로 약관을 건너뛴다.
@MainActor
final class TravelPlannerSessionUITests: XCTestCase {
    private var app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    /// 스텁 인증이 처음 온 사람으로 답한다. 스플래시 → 로그인 → 서버 약관 → 가입 → 홈.
    func testFirstLaunch_agreeingToAllTerms_showsHome() {
        launch(skipOnboarding: false, extraArguments: [UITestLaunchArgument.signupRequired])

        // 스플래시가 지나야 로그인 버튼이 뜬다.
        let apple = app.buttons[Label.appleSignIn]
        XCTAssertTrue(apple.waitForExistence(timeout: Timeout.element))
        apple.tap()

        let agreeAll = app.descendants(matching: .any)[Label.agreeAll].firstMatch
        XCTAssertTrue(agreeAll.waitForExistence(timeout: Timeout.element))
        let start = app.buttons[Label.agreeAndStart]
        XCTAssertFalse(start.isEnabled)

        agreeAll.tap()
        XCTAssertTrue(start.isEnabled)
        start.tap()

        XCTAssertTrue(app.buttons[Label.newTrip].waitForExistence(timeout: Timeout.element))
    }

    /// 로그아웃은 세션을 끝내고, 세션 상태 구독이 `.signedOut` 을 받아 로그인 화면으로 돌려보낸다.
    func testSignOut_fromMyTab_returnsToLogin() {
        launch()
        signIn()

        app.buttons[Label.myTab].tap()
        let signOut = app.buttons[Label.signOut]
        XCTAssertTrue(signOut.waitForExistence(timeout: Timeout.element))
        signOut.tap()

        XCTAssertTrue(app.buttons[Label.appleSignIn].waitForExistence(timeout: Timeout.element))
        XCTAssertTrue(app.buttons[Label.myTab].waitForNonExistence(timeout: Timeout.element))
    }

    /// 빈 상태에서는 헤더 버튼을 숨겨 "새 여행 만들기"가 한 번만 잡혀야 한다.
    func testEmptyHome_showsSingleNewTripButton_thatPushesCreate() {
        launch(extraArguments: [UITestLaunchArgument.sampleEmptyHome])
        signIn()

        XCTAssertTrue(app.staticTexts[Label.emptyHomeTitle].exists)
        XCTAssertEqual(app.buttons.matching(identifier: Label.newTrip).count, 1)

        app.buttons[Label.newTrip].tap()
        XCTAssertTrue(app.navigationBars[Label.createTitle].waitForExistence(timeout: Timeout.element))
    }

    /// 스텁 인증이 탈퇴한 계정으로 답한다. 차단 시트가 뜨고 "확인"을 누르면 로그인 화면으로 돌아간다.
    func testWithdrawnAccount_showsBlockingSheet_thenDismisses() {
        launch(skipOnboarding: false, extraArguments: [UITestLaunchArgument.sampleWithdrawnAccount])

        let apple = app.buttons[Label.appleSignIn]
        XCTAssertTrue(apple.waitForExistence(timeout: Timeout.element))
        apple.tap()

        let title = app.staticTexts[Label.withdrawnAccountTitle]
        XCTAssertTrue(title.waitForExistence(timeout: Timeout.element))
        app.buttons[Label.confirm].tap()

        XCTAssertTrue(title.waitForNonExistence(timeout: Timeout.element))
        XCTAssertTrue(apple.exists)
    }

    private func launch(skipOnboarding: Bool = true, extraArguments: [String] = []) {
        let skip = skipOnboarding ? [UITestLaunchArgument.skipOnboarding] : []
        app.launchArguments = Language.korean + skip + extraArguments
        app.launch()
    }

    private func signIn() {
        let apple = app.buttons[Label.appleSignIn]
        XCTAssertTrue(apple.waitForExistence(timeout: Timeout.element))
        apple.tap()
        XCTAssertTrue(app.buttons[Label.newTrip].waitForExistence(timeout: Timeout.element))
    }
}
