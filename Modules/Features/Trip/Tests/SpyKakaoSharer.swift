//
//  SpyKakaoSharer.swift
//  TripTests
//

@testable import Trip

/// 받은 메시지를 기록하고 `error` 가 있으면 그것으로 실패하는 카카오톡 공유.
@MainActor
final class SpyKakaoSharer: TripKakaoSharing {
    init(error: TripShareError? = nil) {
        self.error = error
    }

    private(set) var shared: [TripShareMessage] = []
    /// 다음 `share` 의 결과. `nil` 이면 성공한다.
    var error: TripShareError?

    func share(_ message: TripShareMessage) async throws(TripShareError) {
        shared.append(message)
        if let error {
            throw error
        }
    }
}
