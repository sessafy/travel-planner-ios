//
//  PlaceCandidateDraft.swift
//  Domain
//

/// 새 장소 후보의 입력값.
public struct PlaceCandidateDraft: Equatable, Sendable {
    public let name: String
    public let address: String?
    public let memo: String?

    public init(name: String, address: String?, memo: String?) {
        self.name = name
        self.address = address
        self.memo = memo
    }
}
