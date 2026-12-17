//
//  TravelPlannerSessionUITests.swift
//  TravelPlannerUITests
//

import XCTest

/// 실행 인자가 테스트마다 달라 `TravelPlannerSmokeUITests` 와 나눈 세션 흐름 테스트.
///
/// 시작 흐름과 탈퇴 계정 차단 팝업는 스플래시 → 로그인을 그대로 지난다.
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
        confirmSignOut()

        XCTAssertTrue(app.buttons[Label.appleSignIn].waitForExistence(timeout: Timeout.element))
        XCTAssertTrue(app.buttons[Label.myTab].waitForNonExistence(timeout: Timeout.element))
    }

    /// 마이 탭의 API 호출(프로필 저장) 중 토큰 갱신이 거절되면 로그인 화면으로 돌아가며 이유를 토스트로 알린다.
    func testSessionExpired_onMyTab_returnsToLoginWithToast() {
        launch(extraArguments: [UITestLaunchArgument.sessionExpiresOnMy])
        signIn()

        app.buttons[Label.myTab].tap()
        // "프로필 변경"은 내 정보를 불러온 뒤에 켜진다.
        let profileEdit = app.buttons[SessionLabel.profileEdit]
        XCTAssertTrue(profileEdit.waitForExistence(timeout: Timeout.element))
        XCTAssertTrue(profileEdit.wait(for: \.isEnabled, toEqual: true, timeout: Timeout.element))
        profileEdit.tap()
        // "저장"도 지금 값을 불러온 뒤에 켜진다. 바꾸지 않은 값 그대로 저장할 수 있다.
        let save = app.buttons[SessionLabel.save]
        XCTAssertTrue(save.waitForExistence(timeout: Timeout.element))
        XCTAssertTrue(save.wait(for: \.isEnabled, toEqual: true, timeout: Timeout.element))
        save.tap()

        // 토스트는 몇 초 뒤 저절로 사라지므로 로그인 화면보다 먼저 확인한다. 둘은 같은 처리에서 함께 바뀐다.
        XCTAssertTrue(expiryToast.waitForExistence(timeout: Timeout.element))
        XCTAssertTrue(app.buttons[Label.appleSignIn].exists)
    }

    /// access token 이 만료된 채 로그아웃하면 `.expired` 가 먼저 온다. 사용자가 고른 로그아웃이라 만료 안내가 없다.
    func testSignOut_afterTokenExpiry_returnsToLoginWithoutToast() {
        launch(extraArguments: [UITestLaunchArgument.signOutAfterExpiry])
        signIn()

        app.buttons[Label.myTab].tap()
        let signOut = app.buttons[Label.signOut]
        XCTAssertTrue(signOut.waitForExistence(timeout: Timeout.element))
        signOut.tap()
        confirmSignOut()

        XCTAssertTrue(app.buttons[Label.appleSignIn].waitForExistence(timeout: Timeout.element))
        // 토스트는 로그인 화면으로 바꾸는 같은 처리에서 채워지므로, 로그인 버튼이 보일 때 없으면 뜨지 않은 것이다.
        XCTAssertFalse(expiryToast.exists)
    }

    /// 홈 인사말의 내 정보 조회가 약관 미동의로 실패하면 탭을 내리고 재동의 화면으로 간다. 동의하면 홈으로 돌아온다.
    func testTermsNotAgreed_agreeing_returnsToHome() {
        launch(extraArguments: [UITestLaunchArgument.termsReagreementRequired])
        tapAppleSignIn()

        let agreeAll = app.descendants(matching: .any)[Label.agreeAll].firstMatch
        XCTAssertTrue(agreeAll.waitForExistence(timeout: Timeout.element))
        XCTAssertFalse(app.buttons[Label.myTab].exists)
        agreeAll.tap()
        app.buttons[Label.agreeAndStart].tap()

        XCTAssertTrue(app.buttons[Label.newTrip].waitForExistence(timeout: Timeout.element))
        XCTAssertTrue(agreeAll.waitForNonExistence(timeout: Timeout.element))
    }

    /// 재동의 화면에서 뒤로 가면 로그아웃하고 로그인 화면이 남는다. 사용자가 고른 것이라 만료 안내가 없다.
    func testTermsNotAgreed_goingBack_returnsToLoginWithoutToast() {
        launch(extraArguments: [UITestLaunchArgument.termsReagreementRequired])
        tapAppleSignIn()

        let agreeAll = app.descendants(matching: .any)[Label.agreeAll].firstMatch
        XCTAssertTrue(agreeAll.waitForExistence(timeout: Timeout.element))
        // 로그인 화면은 제목이 없어 시스템 뒤로 가기 버튼에 이름이 없다. 시스템이 붙이는 식별자로 찾는다.
        app.buttons[SessionLabel.backButtonIdentifier].tap()

        XCTAssertTrue(app.buttons[Label.appleSignIn].waitForExistence(timeout: Timeout.element))
        XCTAssertTrue(agreeAll.waitForNonExistence(timeout: Timeout.element))
        XCTAssertFalse(expiryToast.exists)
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

    /// 스텁 인증이 탈퇴한 계정으로 답한다. 차단 팝업이 뜨고 "확인"을 누르면 로그인 화면으로 돌아간다.
    func testWithdrawnAccount_showsBlockingPopup_thenDismisses() {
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

    /// 토스트는 종류 접두어와 제목을 합친 하나의 접근성 요소다.
    private var expiryToast: XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", SessionLabel.expiredToastTitle))
            .firstMatch
    }

    private func launch(skipOnboarding: Bool = true, extraArguments: [String] = []) {
        let skip = skipOnboarding ? [UITestLaunchArgument.skipOnboarding] : []
        app.launchArguments = Language.korean + skip + extraArguments
        app.launch()
    }

    private func signIn() {
        tapAppleSignIn()
        XCTAssertTrue(app.buttons[Label.newTrip].waitForExistence(timeout: Timeout.element))
    }

    /// 로그아웃 확인 팝업의 "로그아웃"을 누른다. 행 버튼과 이름이 같아 팝업 카드 안에서 찾는다.
    private func confirmSignOut() {
        let popup = app.descendants(matching: .any)[SessionLabel.popupCardIdentifier]
        XCTAssertTrue(popup.waitForExistence(timeout: Timeout.element))
        popup.buttons[Label.signOut].tap()
    }

    private func tapAppleSignIn() {
        let apple = app.buttons[Label.appleSignIn]
        XCTAssertTrue(apple.waitForExistence(timeout: Timeout.element))
        apple.tap()
    }
}

private enum SessionLabel {
    static let expiredToastTitle = "로그인이 만료됐어요"
    static let profileEdit = "프로필 변경"
    static let save = "저장"
    static let backButtonIdentifier = "BackButton"
    /// DesignSystem `PopupLayout.cardIdentifier` 와 같은 값.
    static let popupCardIdentifier = "AppPopupCard"
}
