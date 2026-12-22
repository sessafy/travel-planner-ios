//
//  TripCandidate.swift
//  Trip
//

import Domain

/// 후보 탭의 장소 한 곳. 표시용 값이다.
///
/// 서버 후보에서 만드는 변환은 `TripCandidate+Domain` 에 있다.
public struct TripCandidate: Identifiable, Hashable, Sendable {
    public init(
        id: PlaceCandidateID,
        name: String,
        scheduledDays: [Int],
        address: String?,
        proposer: String?,
        memo: String?,
        likeCount: Int,
        dislikeCount: Int,
        myReaction: TripReaction?,
        reactionGroup: TripReactionCategory?,
        memberReactions: [TripMember.ID: TripReaction] = [:]
    ) {
        self.id = id
        self.name = name
        self.scheduledDays = scheduledDays
        self.address = address
        self.proposer = proposer
        self.memo = memo
        self.likeCount = likeCount
        self.dislikeCount = dislikeCount
        self.myReaction = myReaction
        self.reactionGroup = reactionGroup
        self.memberReactions = memberReactions
    }

    public let id: PlaceCandidateID
    public let name: String
    /// 이 후보가 들어간 일정의 DAY 번호들. 1부터 센다. 일정에 없으면 비어 있다.
    public let scheduledDays: [Int]
    /// 없으면 주소를 그리지 않는다.
    public let address: String?
    /// 제안한 멤버 닉네임. 탈퇴한 회원이면 `nil` 이다(`displayProposer`).
    public let proposer: String?
    /// 없으면 메모 상자를 그리지 않는다.
    public let memo: String?
    public let likeCount: Int
    public let dislikeCount: Int
    public let myReaction: TripReaction?
    /// 서버가 나눈 반응 묶음. 어느 묶음에도 들지 않으면(반응 없음) `nil`.
    public let reactionGroup: TripReactionCategory?
    /// 멤버 id 별 반응(반응 현황). 반응하지 않은 멤버는 키가 없다.
    public let memberReactions: [TripMember.ID: TripReaction]

    /// 제안자 닉네임. 탈퇴한 회원이면 "탈퇴한 회원".
    var displayProposer: String {
        proposer ?? String(localized: "탈퇴한 회원", bundle: .module)
    }

    /// 화면이 먼저 바꿔 보이는 내 반응(`shown`)을 넣어 센 수. 서버 수에서 저장된 내 반응을 빼고 더한다.
    func count(of reaction: TripReaction, showing shown: TripReaction?) -> Int {
        let serverCount = switch reaction {
        case .like: likeCount
        case .dislike: dislikeCount
        }
        return serverCount - (myReaction == reaction ? 1 : 0) + (shown == reaction ? 1 : 0)
    }

    /// "주소 · 제안자 제안". 주소가 없으면 "제안자 제안".
    var addressAndProposer: String {
        let proposed = String(localized: "\(displayProposer) 제안", bundle: .module)
        guard let address else { return proposed }
        return String(localized: "\(address) · \(proposed)", bundle: .module)
    }
}
