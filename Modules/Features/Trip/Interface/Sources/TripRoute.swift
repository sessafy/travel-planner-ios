//
//  TripRoute.swift
//  TripInterface
//

import Navigation

/// Trip 이 제공하는 화면들.
///
/// 다른 피처(Home 등)는 이 값을 `Routing.push` 해 여행 화면으로 간다. 값을 화면으로 바꾸는 것은 App 이다.
/// 연관값에는 식별자만 담는다. 딥링크로도 만들 수 있고, 이동한 화면이 최신 데이터를 다시 읽게 된다.
public enum TripRoute: Route {
    /// 여행 만들기.
    case create
    /// 여행 상세(후보·반응 현황·일정).
    case detail(id: TripID)
}
