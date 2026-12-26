//
//  UITestLaunchArgument.swift
//  TravelPlanner
//

/// 앱과 UI 테스트(`TravelPlannerUITests`)가 함께 쓰는 약속.
///
/// UI 테스트는 앱을 import 할 수 없으므로 이 파일을 두 타깃이 각자 컴파일한다(`Project.app` 참고).
/// 값만 두고 동작은 두지 않는다. 앱 쪽 동작은 모두 DEBUG 에서만 켜진다
/// (`AppContainer.makeLoginView`, `AppContainer.makeUITestAuth`, `AppDelegate`).
enum UITestLaunchArgument {
    /// 스플래시를 건너뛰고(로그인 화면부터) 스텁 인증을 쓴다. 로그인 버튼이 약관 없이 바로 로그인을 마친다(`.completed`).
    static let skipOnboarding = "-UITestSkipOnboarding"
    /// 스텁 인증이 탈퇴한 계정(`AuthError.withdrawnMember`)으로 답해 로그인 버튼이 탈퇴 계정 차단 팝업을 띄운다.
    static let sampleWithdrawnAccount = "-SampleWithdrawnAccount"
    /// 스텁 인증이 처음 온 사람(`.signupRequired`)으로 답해 로그인 버튼이 약관 동의를 push 한다.
    static let signupRequired = "-UITestSignupRequired"
    /// 스텁 여행 저장소(`UITestTripRepository`)가 빈 목록을 준다. 홈이 여행 없는 빈 상태를 그린다.
    static let sampleEmptyHome = "-SampleEmptyHome"
    /// 스텁 회원 저장소가 마이 탭의 프로필 저장에서 세션을 만료시킨다(`UITestAuthRepository.expire()`).
    /// 실제처럼 API 호출 중 토큰 갱신이 거절된 상황이다. 로그인 결과 인자와 함께 쓴다.
    static let sessionExpiresOnMy = "-UITestSessionExpiresOnMy"
    /// 스텁 인증의 로그아웃이 `.expired` 를 먼저 보낸 뒤 `.signedOut` 을 보낸다(access token 이 만료된 채 로그아웃).
    static let signOutAfterExpiry = "-UITestSignOutAfterExpiry"
    /// 스텁 회원 저장소의 내 정보 조회가 약관 재동의 전까지 약관 미동의(`MemberError.termsNotAgreed`)로 실패한다.
    /// 로그인 뒤 홈 인사말이 조회하면 재동의 화면으로 간다. 스텁 약관 저장소의 동의가 이를 푼다. 로그인 결과 인자와 함께 쓴다.
    static let termsReagreementRequired = "-UITestTermsReagreementRequired"
    /// 스텁 앱 설정이 항상 업데이트를 요구해 강제 업데이트 화면이 뜬다. 로그인 결과 인자와 함께 쓴다.
    static let updateRequired = "-UITestUpdateRequired"
    /// 스텁 앱 설정이 심사용 로그인을 켜 로그인 화면에 버튼이 보인다. 로그인 결과 인자와 함께 쓴다.
    static let reviewLoginEnabled = "-UITestReviewLoginEnabled"
    /// 마이 탭(`AppTab.my`) 루트 화면의 접근성 식별자.
    static let myRootIdentifier = "my.root"
}
