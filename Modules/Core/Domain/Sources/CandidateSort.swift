//
//  CandidateSort.swift
//  Domain
//

/// 장소 후보 목록의 정렬.
public enum CandidateSort: Equatable, Sendable {
    /// 추가한 순.
    case added
    /// 반응 많은 순.
    case reaction
}
