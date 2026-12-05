//
//  TripID.swift
//  TripInterface
//

/// 여행 식별자.
///
/// 서버·Domain 엔티티가 아직 없어 문자열을 감싼다. 문자열을 그대로 쓰지 않는 이유는
/// 다른 식별자(장소, 회원)와 섞여 넘어가는 실수를 컴파일러가 막게 하려는 것이다.
public struct TripID: Hashable, Sendable {
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    public let rawValue: String
}
