//
//  SessionNotices.swift
//  TravelPlanner
//

import DesignSystem
import Observation

/// 세션 상태 때문에 사용자에게 알릴 것. 세션 상태 구독(`AppContainer.followSessionStatuses`)이 채우고
/// `RootView` 가 단계 분기 바깥에서 보여 준다.
///
/// 피처와 `Routing` 은 세션을 모른다. 세션 이벤트에서 나오는 안내는 모두 이 객체에 모은다.
/// 약관 재동의는 안내가 아니라 화면 전환이라 여기 두지 않는다(`SessionControlling.requireTermsReagreement()`).
@MainActor
@Observable
final class SessionNotices {
    /// 보여 줄 토스트. 토스트가 닫히면 `nil` 로 돌아간다.
    var toast: AppToast?
    /// 사용자가 직접 로그아웃을 시작했다. 탭에서 처리하는 다음 세션 종료 이벤트가 소비한다.
    private(set) var isUserSignOutExpected = false

    /// 사용자가 로그아웃을 누를 때 서버 호출 **전에** 부른다.
    ///
    /// access token 이 만료된 채 로그아웃하면 `.expired` 가 `.signedOut` 보다 먼저 온다.
    /// 그 `.expired` 를 만료 안내로 보이지 않게 한다. 스트림 전달이 비동기라 로그아웃이 끝난 뒤 지우지 않고
    /// 이벤트가 소비하게 한다(순서와 무관하다).
    func expectUserSignOut() {
        isUserSignOutExpected = true
    }

    /// 새 세션이 시작됐다. 소비되지 않고 남은 로그아웃 표시를 지운다.
    ///
    /// 탭이 아닌 화면(만료 전환 중 등)에서 로그아웃을 눌러 표시가 소비되지 않았으면,
    /// 다시 로그인한 뒤 처음 오는 진짜 만료 안내를 삼키기 때문이다.
    func sessionStarted() {
        isUserSignOutExpected = false
    }

    /// 탭이나 약관 재동의 화면을 보던 중 세션이 끝났다. 사용자 로그아웃 표시를 소비하고, 표시 없이 만료됐을 때만 안내한다.
    func handleSessionEnded(expired: Bool) {
        let wasUserSignOut = isUserSignOutExpected
        isUserSignOutExpected = false
        guard expired, !wasUserSignOut else { return }
        toast = .info(
            String(localized: "로그인이 만료됐어요"),
            message: String(localized: "다시 로그인해 주세요")
        )
    }
}
