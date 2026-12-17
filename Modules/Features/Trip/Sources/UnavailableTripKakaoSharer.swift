//
//  UnavailableTripKakaoSharer.swift
//  Trip
//

/// 카카오 앱 키가 없을 때·데모·프리뷰에서 쓴다. 항상 `.unavailable` 로 실패한다.
public struct UnavailableTripKakaoSharer: TripKakaoSharing {
    public init() {}

    public func share(_: TripShareMessage) async throws(TripShareError) {
        throw .unavailable
    }
}
