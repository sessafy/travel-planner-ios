//
//  TravelPlannerInvitationUITests.swift
//  TravelPlannerUITests
//

import XCTest

/// 초대 링크(`<스킴>://invite/<코드>`)로 들어오는 동행자 흐름.
///
/// 스텁 저장소(`UITestTripRepository`)가 코드마다 정해진 미리보기·참여 결과를 준다.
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
    }

    override func tearDown() async throws {
        app.terminate()
    }

    /// 로그인 전에 연 링크가 로그인 뒤 모달로 뜨는 것(보류 → `markReady()`)도 함께 확인한다.
    func testInvitationLink_reactingToAllCandidates_showsDoneThenClosesToHome() throws {
        launch()
        try app.open(invitationURL(code: InvitationCode.open))
        signIn()

        let join = app.buttons[InvitationLabel.join]
        XCTAssertTrue(join.waitForExistence(timeout: Timeout.element))
        join.tap()

        likeAllCandidates()
        app.buttons[InvitationLabel.close].tap()

        XCTAssertTrue(app.buttons[Label.newTrip].waitForExistence(timeout: Timeout.element))
    }

    /// 이미 참여한 여행의 링크는 "참여하기" 없이 남은 후보 반응으로 가고, 다 남기고 닫으면 여행 상세가 보인다.
    func testJoinedInvitationLink_skipsJoin_reactsThenShowsTripDetail() throws {
        launch()
        try app.open(invitationURL(code: InvitationCode.joined))
        signIn()

        XCTAssertTrue(app.buttons[InvitationLabel.like].waitForExistence(timeout: Timeout.element))
        XCTAssertFalse(app.buttons[InvitationLabel.join].exists)
        likeAllCandidates()
        app.buttons[InvitationLabel.close].tap()

        let reactionsTab = app.descendants(matching: .any)[Label.reactionsTab]
        XCTAssertTrue(reactionsTab.waitForExistence(timeout: Timeout.element))
    }

    /// 인원 초과는 참여할 때 알 수 있어 진입 화면에서 "참여하기" 를 누른 뒤 오류가 뜬다.
    func testFullInvitationLink_showsFullErrorOnJoin_thenGoesHome() throws {
        launch()
        try app.open(invitationURL(code: InvitationCode.full))
        signIn()

        let join = app.buttons[InvitationLabel.join]
        XCTAssertTrue(join.waitForExistence(timeout: Timeout.element))
        join.tap()

        XCTAssertTrue(app.staticTexts[InvitationLabel.fullTitle].waitForExistence(timeout: Timeout.element))
        app.buttons[InvitationLabel.home].tap()

        XCTAssertTrue(app.buttons[Label.newTrip].waitForExistence(timeout: Timeout.element))
    }

    /// 삭제된 여행은 초대 모달 대신 홈 위 가운데 팝업(40_9.2)이 뜨고, "확인" 으로 닫으면 홈이 남는다.
    func testDeletedInvitationLink_showsDeletedPopupOverHome_thenConfirmCloses() throws {
        launch()
        try app.open(invitationURL(code: InvitationCode.deleted))
        signIn()

        XCTAssertTrue(app.staticTexts[InvitationLabel.deletedTitle].waitForExistence(timeout: Timeout.element))
        app.buttons[InvitationLabel.confirm].tap()

        XCTAssertTrue(app.staticTexts[InvitationLabel.deletedTitle].waitForNonExistence(timeout: Timeout.element))
        XCTAssertTrue(app.buttons[Label.newTrip].isHittable)
    }

    /// 확정된 여행은 참여하면 같은 모달이 읽기 전용 일정(서버 일정)으로 바뀌고, 뒤로 버튼이 모달을 닫는다.
    func testConfirmedInvitationLink_join_showsReadOnlySchedule_thenBackGoesHome() throws {
        launch()
        try app.open(invitationURL(code: InvitationCode.confirmed))
        signIn()

        let join = app.buttons[InvitationLabel.join]
        XCTAssertTrue(join.waitForExistence(timeout: Timeout.element))
        join.tap()

        XCTAssertTrue(app.staticTexts[InvitationLabel.readOnlyNotice].waitForExistence(timeout: Timeout.element))
        // 일정 행은 번호와 이름을 한 요소로 묶어 읽히므로 이름이 들어 있는지로 찾는다.
        let place = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", InvitationLabel.firstSchedulePlace))
            .firstMatch
        XCTAssertTrue(place.waitForExistence(timeout: Timeout.element))
        app.buttons[InvitationLabel.back].tap()

        XCTAssertTrue(app.buttons[Label.newTrip].waitForExistence(timeout: Timeout.element))
    }

    /// 초대 조회가 끝나지 않아도 로딩 화면의 닫기로 모달을 닫고 홈으로 돌아간다.
    func testSlowInvitationLink_closeWhileLoading_goesHome() throws {
        launch()
        try app.open(invitationURL(code: InvitationCode.slow))
        signIn()

        let close = app.buttons[InvitationLabel.close]
        XCTAssertTrue(close.waitForExistence(timeout: Timeout.element))
        XCTAssertFalse(app.buttons[InvitationLabel.join].exists)
        close.tap()

        XCTAssertTrue(app.buttons[Label.newTrip].waitForExistence(timeout: Timeout.element))
    }

    /// 완료 화면이 뜰 때까지 후보마다 좋아요를 누른다.
    private func likeAllCandidates() {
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
    }

    /// 실행 인자를 정해 앱을 띄운다. 테스트마다 인자가 달라 `setUp` 에서 띄우지 않는다.
    private func launch(extraArguments: [String] = []) {
        app.launchArguments = Language.korean + [UITestLaunchArgument.skipOnboarding] + extraArguments
        app.launch()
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

/// `UITestTripRepository` 의 초대 코드. UI 테스트는 앱 모듈을 import 하지 않으므로 값만 맞춘다.
private enum InvitationCode {
    static let pathPrefix = "invite/"
    static let open = "K7Q2MX"
    static let full = "FULL44"
    static let confirmed = "D0NE27"
    static let deleted = "GONE00"
    /// 이미 동행자로 참여한 여행.
    static let joined = "J01NED"
    /// 조회가 오래 걸려 로딩 화면이 남는다.
    static let slow = "SL0W00"
}

private enum InvitationLabel {
    static let join = "참여하기"
    static let like = "좋아요"
    static let done = "반응을 모두 남겼어요"
    static let close = "닫기"
    static let fullTitle = "참여 인원이 다 찼어요"
    static let deletedTitle = "삭제된 여행이에요"
    static let confirm = "확인"
    /// `UITestTripRepository` 일정 1일차의 첫 장소.
    static let firstSchedulePlace = "UI 테스트 바다"
    static let home = "홈으로"
    static let readOnlyNotice = "계획자가 확정한 일정이에요. 보기만 할 수 있어요"
    static let back = "뒤로"
}

private enum InfoKey {
    static let appURLScheme = "APP_URL_SCHEME"
}
