//
//  ScheduleItem.swift
//  Domain
//

/// 일정 하루에 들어간 장소 하나.
public struct ScheduleItem: Equatable, Sendable {
    public let id: ScheduleItemID
    /// 이 항목을 만든 장소 후보.
    public let candidateID: PlaceCandidateID
    public let name: String
    public let address: String?

    public init(id: ScheduleItemID, candidateID: PlaceCandidateID, name: String, address: String?) {
        self.id = id
        self.candidateID = candidateID
        self.name = name
        self.address = address
    }
}
