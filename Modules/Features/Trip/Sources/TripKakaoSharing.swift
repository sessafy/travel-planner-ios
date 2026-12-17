//
//  TripKakaoSharing.swift
//  Trip
//

/// 카카오톡으로 메시지를 보낸다. 구현(카카오 SDK)은 App 이 주입한다. 이 모듈은 SDK 를 모른다.
///
/// 카카오톡을 열면 끝난다. 사용자가 카카오톡에서 실제로 보냈는지는 알 수 없다.
@MainActor
public protocol TripKakaoSharing {
    func share(_ message: TripShareMessage) async throws(TripShareError)
}
