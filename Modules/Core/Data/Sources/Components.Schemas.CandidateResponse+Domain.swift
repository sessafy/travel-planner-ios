//
//  Components.Schemas.CandidateResponse+Domain.swift
//  Data
//

import Domain
import Networking

/// 생성 모델을 도메인 모델로 바꾼다. 정수 폭(`Int32`)은 도메인에서 `Int` 로 넓힌다.
extension Components.Schemas.CandidateResponse {
    func toDomain() -> PlaceCandidate {
        PlaceCandidate(
            id: PlaceCandidateID(candidateId),
            name: name,
            address: address,
            memo: memo,
            suggester: suggester.map { CandidateSuggester(memberID: $0.memberId, nickname: $0.nickname) },
            likeCount: Int(likeCount),
            dislikeCount: Int(dislikeCount),
            myReaction: myReaction?.toDomain(),
            scheduledDays: scheduledDays.map(Int.init)
        )
    }
}

extension Components.Schemas.CandidateResponse.MyReactionPayload {
    /// 생성 enum 은 닫혀 있어 새 값이 오면 디코딩이 먼저 실패한다. 그래서 여기는 닫힌 switch 다.
    func toDomain() -> PlaceReaction {
        switch self {
        case .like:
            .like
        case .dislike:
            .dislike
        }
    }
}
