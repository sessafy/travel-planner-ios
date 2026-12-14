//
//  TripResult.swift
//  Trip
//

import Domain

/// 병렬 읽기(`async let`)의 실패를 값으로 받는다. 모두 끝난 뒤 정해진 순서로 실패 하나를 고를 수 있다.
enum TripResult {
    static func of<Value: Sendable>(
        _ operation: @Sendable () async throws(TripError) -> Value
    ) async -> Result<Value, TripError> {
        do {
            return try await .success(operation())
        } catch {
            return .failure(error)
        }
    }
}
