//
//  TripID.swift
//  Domain
//

/// 여행 식별자. 서버의 `tripId`(64비트 정수)를 감싼다.
///
/// 정수를 그대로 쓰지 않는 이유는 다른 식별자(장소, 회원)와 섞여 넘어가는 실수를 컴파일러가 막게 하려는 것이다.
/// Route(`TripRoute`)와 Domain 엔티티가 같은 타입을 쓰도록 Domain 에 둔다.
public struct TripID: Hashable, Sendable {
    public init(_ rawValue: Int64) {
        self.rawValue = rawValue
    }

    public let rawValue: Int64
}
