//
//  HomeRoute.swift
//  HomeInterface
//

import Navigation

/// Home 이 제공하는 화면들.
///
/// 지금 Home 은 탭 루트 하나뿐이라 push 할 화면이 없다. 여행 상세·만들기는 Trip 소유라
/// Home 은 `TripRoute` 를 push 한다. Home 안에 새 화면이 생기면 여기에 case 를 더한다.
public enum HomeRoute: Route {}
