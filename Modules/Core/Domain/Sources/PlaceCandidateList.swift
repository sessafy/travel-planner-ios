//
//  PlaceCandidateList.swift
//  Domain
//

/// 여행의 장소 후보 목록.
public struct PlaceCandidateList: Equatable, Sendable {
    public let candidates: [PlaceCandidate]
    /// 확정된 여행에서 일정 밖이라 목록에서 빠진 후보 수. 확정 전에는 0 이다.
    public let hiddenCount: Int

    public init(candidates: [PlaceCandidate], hiddenCount: Int) {
        self.candidates = candidates
        self.hiddenCount = hiddenCount
    }
}
