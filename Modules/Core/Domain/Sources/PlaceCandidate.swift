//
//  PlaceCandidate.swift
//  Domain
//

/// 여행의 장소 후보 하나.
public struct PlaceCandidate: Equatable, Sendable {
    public let id: PlaceCandidateID
    public let name: String
    public let address: String?
    public let memo: String?
    /// 제안한 사람. 탈퇴한 회원이면 nil 이다.
    public let suggester: CandidateSuggester?
    public let likeCount: Int
    public let dislikeCount: Int
    /// 내 반응. 반응하지 않았으면 nil 이다.
    public let myReaction: PlaceReaction?
    /// 이 후보가 들어간 일정의 DAY 번호들. 일정에 없으면 비어 있다.
    public let scheduledDays: [Int]

    public init(
        id: PlaceCandidateID,
        name: String,
        address: String?,
        memo: String?,
        suggester: CandidateSuggester?,
        likeCount: Int,
        dislikeCount: Int,
        myReaction: PlaceReaction?,
        scheduledDays: [Int]
    ) {
        self.id = id
        self.name = name
        self.address = address
        self.memo = memo
        self.suggester = suggester
        self.likeCount = likeCount
        self.dislikeCount = dislikeCount
        self.myReaction = myReaction
        self.scheduledDays = scheduledDays
    }
}
