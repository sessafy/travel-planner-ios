//
//  Components.Schemas.InvitationPreviewResponse+Domain.swift
//  Data
//

import Domain
import Networking

/// 생성 모델을 도메인 모델로 바꾼다. 날짜 문자열이 명세 형식이 아니면 서버 계약 위반이라 `.unavailable` 이다.
extension Components.Schemas.InvitationPreviewResponse {
    func toDomain() throws(InvitationError) -> InvitationPreview {
        guard let start = LocalDate(isoString: startDate), let end = LocalDate(isoString: endDate) else {
            throw .unavailable
        }
        return InvitationPreview(
            tripID: TripID(tripId),
            title: title,
            region: region.toDomain(),
            startDate: start,
            endDate: end,
            phase: status.toDomain(),
            plannerNickname: plannerNickname,
            plannerProfile: plannerProfile.toDomain(),
            memberCount: Int(memberCount),
            maxMemberCount: Int(maxMemberCount),
            candidateCount: Int(candidateCount)
        )
    }
}

extension Components.Schemas.InvitationPreviewResponse.StatusPayload {
    /// 생성 enum 은 닫혀 있어 새 값이 오면 디코딩이 먼저 실패한다. 그래서 여기는 닫힌 switch 다.
    func toDomain() -> TripPhase {
        switch self {
        case .collecting:
            .collecting
        case .confirmed:
            .confirmed
        }
    }
}
