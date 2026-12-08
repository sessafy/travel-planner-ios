//
//  TravelPlannerInvitationUITests.swift
//  TravelPlannerUITests
//

import XCTest

/// 초대 링크(`<스킴>://invite/<코드>`)로 들어오는 동행자 흐름.
///
/// 서버 연동 전이라 코드마다 정해진 샘플 결과가 뜬다(`TripInvitationOutcome.sample(for:)`).
/// 세부 분기는 유닛 테스트(`DeepLinkParserTests`, `AppRouterDeepLinkModalTests`, Trip 테스트)가 맡고
/// 여기서는 링크 → 모달 → 화면 전환이 E2E 로 이어지는지만 본다.
///
/// `app.open(_:)` 은 앱을 다시 띄우고 로그인은 메모리에만 있으므로, 링크를 먼저 열고 로그인한다.
/// 링크는 로그인 뒤 탭이 보일 때(`markReady()`) 열린다.
@MainActor
final class TravelPlannerInvitationUITests: XCTestCase {
    private var app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = Language.korean + [UITestLaunchArgument.skipOnboarding]
        app.launch()
    }

    override func tearDown() async throws {
        app.terminate()
    }

    /// 로그인 전에 연 링크가 로그인 뒤 모달로 뜨는 것(보류 → `markReady()`)도 함께 확인한다.
    func testInvitationLink_reactingToAllCandidates_showsDoneThenClosesToHome() throws {
        try app.open(invitationURL(code: InvitationCode.open))
        signIn()

        let join = app.buttons[InvitationLabel.join]
        XCTAssertTrue(join.waitForExistence(timeout: Timeout.element))
        join.tap()

        // 카드가 바뀌는 동안 반응 버튼은 탭을 받지 않고(무시된 탭은 버려진다) 위치도 움직인다.
        // 그래서 횟수를 정하지 않고 완료 화면이 뜰 때까지 누를 수 있으면 누른다.
        // 마감은 탭할 때마다 다시 잡아 카드 한 장당 `Timeout.element` 를 준다.
        let like = app.buttons[InvitationLabel.like]
        let done = app.staticTexts[InvitationLabel.done]
        var taps = 0
        var deadline = Date().addingTimeInterval(Timeout.element)
        // 넘어가지 않는 회귀에서도 탭마다 마감이 늘어 끝나지 않으므로 루프 전체 상한을 따로 둔다.
        let hardStop = Date().addingTimeInterval(Timeout.element * InvitationTiming.maxCards)
        while !done.exists, Date() < deadline, Date() < hardStop {
            if like.isHittable {
                like.tap()
                taps += 1
                deadline = Date().addingTimeInterval(Timeout.element)
            } else {
                RunLoop.current.run(until: Date().addingTimeInterval(InvitationTiming.poll))
            }
        }
        XCTAssertTrue(
            done.waitForExistence(timeout: Timeout.element),
            "좋아요 \(taps)회 탭 후에도 완료 화면이 없음"
        )
        app.buttons[InvitationLabel.close].tap()

        XCTAssertTrue(app.buttons[Label.newTrip].waitForExistence(timeout: Timeout.element))
    }

    func testFullInvitationLink_showsFullError_thenGoesHome() throws {
        try app.open(invitationURL(code: InvitationCode.full))
        signIn()

        XCTAssertTrue(app.staticTexts[InvitationLabel.fullTitle].waitForExistence(timeout: Timeout.element))
        app.buttons[InvitationLabel.home].tap()

        XCTAssertTrue(app.buttons[Label.newTrip].waitForExistence(timeout: Timeout.element))
    }

    /// 로그인하면 보류된 초대 모달이 홈을 덮으므로 홈이 아니라 로그인 버튼만 확인한다.
    private func signIn() {
        let apple = app.buttons[Label.appleSignIn]
        XCTAssertTrue(apple.waitForExistence(timeout: Timeout.element))
        apple.tap()
    }

    /// 스킴은 `AppConstants.urlScheme` 이 이 타깃 Info.plist 로 넘어온 값이다(`Target.uiTestTarget`).
    private func invitationURL(code: String) throws -> URL {
        let scheme = try XCTUnwrap(
            Bundle(for: Self.self).object(forInfoDictionaryKey: InfoKey.appURLScheme) as? String,
            "UI 테스트 타깃 Info.plist 에 \(InfoKey.appURLScheme) 이 없습니다."
        )
        return try XCTUnwrap(URL(string: "\(scheme)://\(InvitationCode.pathPrefix)\(code)"))
    }
}

private enum InvitationTiming {
    /// 반응 루프에서 버튼을 누를 수 없을 때 다시 보기 전에 쉬는 시간(초).
    static let poll: TimeInterval = 0.2
    /// 반응 루프 전체 상한을 카드 몇 장 분량(`Timeout.element` 배수)으로 둘지. 샘플 후보 수보다 넉넉하게 둔다.
    static let maxCards: TimeInterval = 10
}

/// `TripInvitationOutcome+Sample` 의 샘플 코드. UI 테스트는 앱 모듈을 import 하지 않으므로 값만 맞춘다.
private enum InvitationCode {
    static let pathPrefix = "invite/"
    static let open = "K7Q2MX"
    static let full = "FULL44"
}

private enum InvitationLabel {
    static let join = "참여하기"
    static let like = "좋아요"
    static let done = "반응을 모두 남겼어요"
    static let close = "닫기"
    static let fullTitle = "참여 인원이 다 찼어요"
    static let home = "홈으로"
}

private enum InfoKey {
    static let appURLScheme = "APP_URL_SCHEME"
}
