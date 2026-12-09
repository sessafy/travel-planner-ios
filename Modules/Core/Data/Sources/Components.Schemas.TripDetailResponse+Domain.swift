//
//  Components.Schemas.TripDetailResponse+Domain.swift
//  Data
//

import Domain
import Networking

/// 생성 모델을 도메인 모델로 바꾼다. 날짜 문자열이 명세 형식이 아니면 서버 계약 위반이라 `.unavailable` 이다.
extension Components.Schemas.TripDetailResponse {
    func toDomain() throws(TripError) -> TripDetail {
        guard let start = LocalDate(isoString: startDate), let end = LocalDate(isoString: endDate) else {
            throw .unavailable
        }
        return TripDetail(
            id: TripID(tripId),
            title: title,
            region: region.toDomain(),
            startDate: start,
            endDate: end,
            phase: status.toDomain(),
            inviteCode: inviteCode,
            maxMemberCount: Int(maxMemberCount),
            participants: members.map { $0.toDomain() },
            myRole: myRole.toDomain()
        )
    }
}

extension Components.Schemas.TripDetailResponse.StatusPayload {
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

extension Components.Schemas.TripDetailResponse.MyRolePayload {
    func toDomain() -> TripRole {
        switch self {
        case .planner:
            .planner
        case .companion:
            .companion
        }
    }
}

extension Components.Schemas.TripMemberResponse {
    func toDomain() -> TripParticipant {
        TripParticipant(memberID: memberId, nickname: nickname, profile: profile.toDomain(), role: role.toDomain())
    }
}

extension Components.Schemas.TripMemberResponse.RolePayload {
    func toDomain() -> TripRole {
        switch self {
        case .planner:
            .planner
        case .companion:
            .companion
        }
    }
}
