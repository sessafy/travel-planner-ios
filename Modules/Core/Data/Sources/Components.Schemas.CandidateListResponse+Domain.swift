//
//  Components.Schemas.CandidateListResponse+Domain.swift
//  Data
//

import Domain
import Networking

extension Components.Schemas.CandidateListResponse {
    func toDomain() -> PlaceCandidateList {
        PlaceCandidateList(
            candidates: candidates.map { $0.toDomain() },
            hiddenCount: Int(hiddenCandidateCount)
        )
    }
}
