//
//  UITestLaunchArgument.swift
//  TravelPlanner
//

/// 앱과 UI 테스트(`TravelPlannerUITests`)가 함께 쓰는 약속.
///
/// UI 테스트는 앱을 import 할 수 없으므로 이 파일을 두 타깃이 각자 컴파일한다(`Project.app` 참고).
/// 값만 두고 동작은 두지 않는다. 앱 쪽 동작은 모두 DEBUG 에서만 켜진다
/// (`AppContainer.makeItemRepository`, `AppContainer.makeLoginView`, `AppContainer.makeUITestAuth`, `AppDelegate`).
enum UITestLaunchArgument {
    /// 이 인자로 실행하면 항목 저장소가 네트워크 대신 `UITestItemRepository` 를 쓴다.
    static let stubItems = "-UITestStubItems"
    /// `UITestItemRepository` 가 돌려주는 항목의 제목. 홈이 항목 목록을 더는 그리지 않아 저장소 유닛 테스트만 쓴다.
    static let stubItemTitle = "UI 테스트 항목"
    /// 스플래시를 건너뛰고(로그인 화면부터) 스텁 인증을 쓴다. 로그인 버튼이 약관 없이 바로 로그인을 마친다(`.completed`).
    static let skipOnboarding = "-UITestSkipOnboarding"
    /// 스텁 인증이 탈퇴한 계정(`AuthError.withdrawnMember`)으로 답해 로그인 버튼이 탈퇴 계정 차단 시트를 띄운다.
    static let sampleWithdrawnAccount = "-SampleWithdrawnAccount"
    /// 스텁 인증이 처음 온 사람(`.signupRequired`)으로 답해 로그인 버튼이 약관 동의를 push 한다.
    static let signupRequired = "-UITestSignupRequired"
    /// 스텁 여행 저장소(`UITestTripRepository`)가 빈 목록을 준다. 홈이 여행 없는 빈 상태를 그린다.
    static let sampleEmptyHome = "-SampleEmptyHome"
    /// 마이 탭(`AppTab.my`) 루트 화면의 접근성 식별자.
    static let myRootIdentifier = "my.root"
}
