//
//  TravelPlannerSmokeUITests.swift
//  TravelPlannerUITests
//

import XCTest

/// 앱을 실제로 띄워 로그인 → 탭 전환, 그리고 로그인 전에 온 딥링크가 이어지는지만 확인하는 스모크 테스트.
///
/// `UITestLaunchArgument.skipOnboarding` 으로 실행해 스플래시를 건너뛰고 스텁 인증을 쓰므로
/// 로그인 버튼을 누르면 약관 없이 바로 홈이 뜬다. 홈은 샘플 상태를 그리므로 네트워크가 필요 없다.
/// 세부 분기는 유닛 테스트(`AppRouterTests`, `DeepLinkParserTests`)가 맡는다. 여기서는 조립이 E2E 로 통하는지만 본다.
@MainActor
final class TravelPlannerSmokeUITests: XCTestCase {
    private var app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        // 라벨은 한국어로 찾는다. 번역이 추가돼도 시뮬레이터 언어와 상관없이 같은 라벨이 나오도록 언어를 고정한다.
        app.launchArguments = Language.korean + [UITestLaunchArgument.skipOnboarding]
        app.launch()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    func testSignIn_thenSwitchingTabs_showsEachTabRoot() {
        signIn()

        // 탭 막대는 시스템 것이 아니라 `app.tabBars` 로 찾을 수 없다. 버튼 라벨로 찾는다.
        app.buttons[Label.myTab].tap()
        XCTAssertTrue(myRoot.waitForExistence(timeout: Timeout.element))

        app.buttons[Label.homeTab].tap()
        XCTAssertTrue(homeCreateButton.waitForExistence(timeout: Timeout.element))
    }

    /// 로그인은 메모리에만 있어 링크로 앱이 다시 뜨면 로그인 화면부터 나온다.
    /// 링크는 `AppRouter` 가 보류했다가 로그인 뒤 탭이 보이면(`markReady()`) 연다.
    func testDeepLinkBeforeSignIn_opensTripDetailAfterSignIn() throws {
        try app.open(tripURL())

        let apple = app.buttons[Label.appleSignIn]
        XCTAssertTrue(apple.waitForExistence(timeout: Timeout.element))
        apple.tap()

        let detailTab = app.descendants(matching: .any)[Label.reactionsTab]
        XCTAssertTrue(detailTab.waitForExistence(timeout: Timeout.element))
    }

    /// 링크로 연 여행 상세에서 "반응 현황" 탭을 누르면 응답 진행 요약이 보이는지 본다.
    func testDeepLinkTripDetail_tappingReactionsTab_showsResponseProgress() throws {
        try app.open(tripURL())

        let apple = app.buttons[Label.appleSignIn]
        XCTAssertTrue(apple.waitForExistence(timeout: Timeout.element))
        apple.tap()

        let reactionsTab = app.descendants(matching: .any)[Label.reactionsTab]
        XCTAssertTrue(reactionsTab.waitForExistence(timeout: Timeout.element))
        reactionsTab.tap()

        let progress = app.staticTexts.containing(
            NSPredicate(format: "label BEGINSWITH %@", Label.responseProgress)
        ).firstMatch
        XCTAssertTrue(progress.waitForExistence(timeout: Timeout.element))
    }

    /// 홈의 "새 여행 만들기"가 여행 만들기 화면을 push 하고, push 된 화면에서는 탭 막대가 사라지는지 본다.
    func testNewTrip_pushesCreateScreenAndHidesTabBar() {
        signIn()
        XCTAssertTrue(app.buttons[Label.myTab].exists)

        homeCreateButton.tap()

        XCTAssertTrue(app.navigationBars[Label.createTitle].waitForExistence(timeout: Timeout.element))
        XCTAssertTrue(app.buttons[Label.myTab].waitForNonExistence(timeout: Timeout.element))
    }

    /// 홈 앱바의 프로필 버튼이 마이 탭으로 바꾸는지 본다. 피처 → App 탭 전환 연결(`TabRootView`)을 E2E 로 확인한다.
    func testHomeProfileButton_switchesToMyTab() {
        signIn()

        app.buttons[Label.profile].tap()

        XCTAssertTrue(myRoot.waitForExistence(timeout: Timeout.element))
    }

    private func signIn() {
        let apple = app.buttons[Label.appleSignIn]
        XCTAssertTrue(apple.waitForExistence(timeout: Timeout.element))
        apple.tap()
        XCTAssertTrue(homeCreateButton.waitForExistence(timeout: Timeout.element))
    }

    private var myRoot: XCUIElement {
        app.descendants(matching: .any)[UITestLaunchArgument.myRootIdentifier]
    }

    private var homeCreateButton: XCUIElement {
        app.buttons[Label.newTrip]
    }

    /// 스킴은 `AppConstants.urlScheme` 이 이 타깃 Info.plist 로 넘어온 값이다(`Target.uiTestTarget`).
    private func tripURL() throws -> URL {
        let scheme = try XCTUnwrap(
            Bundle(for: Self.self).object(forInfoDictionaryKey: InfoKey.appURLScheme) as? String,
            "UI 테스트 타깃 Info.plist 에 \(InfoKey.appURLScheme) 이 없습니다."
        )
        return try XCTUnwrap(URL(string: "\(scheme)://\(DeepLinkPath.trip)"))
    }
}

/// UI 테스트 파일들이 함께 쓴다.
enum Label {
    static let appleSignIn = "Apple로 시작하기"
    static let homeTab = "홈"
    static let myTab = "마이"
    static let profile = "프로필"
    static let newTrip = "새 여행 만들기"
    static let reactionsTab = "반응 현황"
    static let createTitle = "여행 만들기"
    static let responseProgress = "응답 진행"
    static let agreeAll = "전체 동의"
    static let agreeAndStart = "동의하고 시작"
    static let signOut = "로그아웃"
    static let emptyHomeTitle = "아직 여행이 없어요"
    static let withdrawnAccountTitle = "탈퇴 처리된 계정이에요"
    static let confirm = "확인"
}

/// UI 테스트 파일들이 함께 쓴다.
enum Language {
    static let korean = ["-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR"]
}

private enum InfoKey {
    static let appURLScheme = "APP_URL_SCHEME"
}

private enum DeepLinkPath {
    static let trip = "home/trips/101"
}

/// UI 테스트 파일들이 함께 쓴다.
enum Timeout {
    static let element: TimeInterval = 10
}
