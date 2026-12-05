//
//  TripCandidate.swift
//  Trip
//

/// 후보 탭의 장소 한 곳. 표시용 값이다.
public struct TripCandidate: Identifiable, Hashable, Sendable {
    public init(
        id: String,
        name: String,
        dayNumber: Int,
        address: String,
        proposer: String,
        memo: String?,
        likeCount: Int,
        dislikeCount: Int,
        myReaction: TripReaction?
    ) {
        self.id = id
        self.name = name
        self.dayNumber = dayNumber
        self.address = address
        self.proposer = proposer
        self.memo = memo
        self.likeCount = likeCount
        self.dislikeCount = dislikeCount
        self.myReaction = myReaction
    }

    public let id: String
    public let name: String
    /// 몇째 날 후보인지. 1부터 센다.
    public let dayNumber: Int
    public let address: String
    /// 제안한 동행자 닉네임.
    public let proposer: String
    /// 없으면 메모 상자를 그리지 않는다.
    public let memo: String?
    public let likeCount: Int
    public let dislikeCount: Int
    public let myReaction: TripReaction?
}
