//
//  TripDetail.swift
//  Domain
//

/// 여행 하나의 기본 정보와 참여자.
public struct TripDetail: Equatable, Sendable {
    public let id: TripID
    public let title: String
    public let region: Region
    public let startDate: LocalDate
    public let endDate: LocalDate
    public let phase: TripPhase
    /// 동행자를 부르는 초대 코드.
    public let inviteCode: String
    /// 참여할 수 있는 최대 인원(계획자 포함).
    public let maxMemberCount: Int
    public let participants: [TripParticipant]
    /// 이 여행에서 내 역할.
    public let myRole: TripRole

    public init(
        id: TripID,
        title: String,
        region: Region,
        startDate: LocalDate,
        endDate: LocalDate,
        phase: TripPhase,
        inviteCode: String,
        maxMemberCount: Int,
        participants: [TripParticipant],
        myRole: TripRole
    ) {
        self.id = id
        self.title = title
        self.region = region
        self.startDate = startDate
        self.endDate = endDate
        self.phase = phase
        self.inviteCode = inviteCode
        self.maxMemberCount = maxMemberCount
        self.participants = participants
        self.myRole = myRole
    }
}
