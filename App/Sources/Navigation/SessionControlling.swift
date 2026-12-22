//
//  SessionControlling.swift
//  TravelPlanner
//

/// 시작 단계(스플래시 → 로그인 → 탭)를 바꾸는 창구.
///
/// `AppRouter` 가 채택하고, 화면 생성(`AppContainer.makeView(for:router:session:)`)이 받아
/// 피처에는 클로저(`onAgree`, `onSignOut`, `onWithdraw`)로만 넘긴다.
/// 피처가 보는 `Routing`(Navigation 모듈)에 세션 개념을 넣지 않기 위해서다.
@MainActor
protocol SessionControlling: AnyObject {
    /// 지금 시작 단계. 세션 상태 구독이 로그인 상태일 때만 로그인 화면으로 돌려보내는 데 쓴다.
    var phase: LaunchPhase { get }
    /// 약관 재동의 화면을 보는 중인지. 세션은 살아 있지만 단계는 `.signedOut` 이라, 만료를 놓치지 않으려고 따로 본다.
    var isReagreeingToTerms: Bool { get }
    /// 스플래시를 마친다. 저장된 세션이 있으면 탭으로, 없으면 로그인 화면으로 간다.
    /// 스플래시 단계가 아니면 아무 일도 하지 않는다.
    func finishSplash(isSignedIn: Bool)
    /// 로그인(약관 동의까지)을 마치고 탭을 보인다.
    func completeSignIn()
    /// 로그아웃·탈퇴 뒤 로그인 화면으로 돌아간다. 탭 스택과 모달을 비운다.
    func signOut()
    /// 탭을 보는 중 약관 재동의가 필요해졌다(내 정보 조회가 `TERMS_NOT_AGREED`).
    /// 토큰은 그대로 두고 탭을 내린 뒤, 로그인 화면 위에 재동의 화면을 올린다. 동의하면 `completeSignIn()` 으로 탭에 돌아오고,
    /// 뒤로 가면 재동의 화면이 로그아웃한다. 탭 단계가 아니면 아무 일도 하지 않는다(여러 화면이 함께 알려도 한 번만 바뀐다).
    func requireTermsReagreement()
}
