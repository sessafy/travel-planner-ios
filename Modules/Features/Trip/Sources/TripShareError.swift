//
//  TripShareError.swift
//  Trip
//

/// 카카오톡 공유 실패.
public enum TripShareError: Error, Equatable, Sendable {
    /// 앱 키가 없어 카카오 SDK 를 쓸 수 없다.
    case unavailable
    /// 메시지 검증·카카오톡 열기·웹 공유가 모두 실패했다.
    case failed
}
