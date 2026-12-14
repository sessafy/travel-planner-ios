//
//  PlaceCandidateID.swift
//  Domain
//

/// 장소 후보 식별자. 서버의 `candidateId`(64비트 정수)를 감싼다.
///
/// `TripID` 와 같은 이유로 정수를 그대로 쓰지 않는다. Route(`TripRoute`)도 같은 타입을 쓴다.
public struct PlaceCandidateID: Hashable, Sendable {
    public init(_ rawValue: Int64) {
        self.rawValue = rawValue
    }

    public let rawValue: Int64
}
