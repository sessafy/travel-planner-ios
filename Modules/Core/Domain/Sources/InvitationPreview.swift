//
//  InvitationPreview.swift
//  Domain
//

/// 초대 링크·코드로 미리 본 여행. 참여하기 전, 멤버가 아니어도 볼 수 있는 정보다.
public struct InvitationPreview: Equatable, Sendable {
    public let tripID: TripID
    public let title: String
    public let region: Region
    public let startDate: LocalDate
    public let endDate: LocalDate
    public let phase: TripPhase
    public let plannerNickname: String
    public let plannerProfile: MemberProfile
    /// 지금 참여한 인원(계획자 포함).
    public let memberCount: Int
    /// 참여할 수 있는 최대 인원(계획자 포함).
    public let maxMemberCount: Int
    /// 지금까지 모인 장소 후보 수.
    public let candidateCount: Int

    public init(
        tripID: TripID,
        title: String,
        region: Region,
        startDate: LocalDate,
        endDate: LocalDate,
        phase: TripPhase,
        plannerNickname: String,
        plannerProfile: MemberProfile,
        memberCount: Int,
        maxMemberCount: Int,
        candidateCount: Int
    ) {
        self.tripID = tripID
        self.title = title
        self.region = region
        self.startDate = startDate
        self.endDate = endDate
        self.phase = phase
        self.plannerNickname = plannerNickname
        self.plannerProfile = plannerProfile
        self.memberCount = memberCount
        self.maxMemberCount = maxMemberCount
        self.candidateCount = candidateCount
    }
}
