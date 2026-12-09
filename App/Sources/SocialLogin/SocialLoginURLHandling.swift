//
//  SocialLoginURLHandling.swift
//  TravelPlanner
//

import Foundation

/// 소셜 로그인 SDK 가 앱으로 돌려보낸 콜백 URL 을 처리한다.
///
/// 딥링크와 같은 `onOpenURL` 로 들어오므로 라우터보다 먼저 묻는다.
@MainActor
protocol SocialLoginURLHandling {
    /// 이 SDK 의 콜백이면 처리하고 `true`, 아니면 `false`.
    func handle(_ url: URL) -> Bool
}
