//
//  TripPasteboard.swift
//  Trip
//

/// 초대 코드·링크를 쓰는 클립보드. 테스트에서 시스템 클립보드를 건드리지 않도록 주입한다.
/// 클립보드는 UI 상태라 메인 액터에 격리한다.
@MainActor
protocol TripPasteboard {
    func copy(_ text: String)
}
