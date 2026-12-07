//
//  LaunchPhase.swift
//  TravelPlanner
//

/// 앱 시작 단계. `RootView` 가 이 값으로 스플래시·로그인 흐름·탭을 바꿔 끼운다.
///
/// 로그인 상태는 아직 메모리에만 있어 앱을 다시 켜면 `.splash` 부터 시작한다.
enum LaunchPhase: Equatable {
    case splash
    case signedOut
    case signedIn
}
