//
//  CandidateResponseFixture.swift
//  DataTests
//

import Domain
import Foundation
import Networking
import OpenAPIRuntime

/// 후보·반응 Remote 테스트가 함께 쓰는 생성 모델 표본과 기대 도메인 값.
enum CandidateResponseFixture {
    static func draft() -> PlaceCandidateDraft {
        PlaceCandidateDraft(name: "강릉 중앙시장", address: nil, memo: nil)
    }

    static func candidateResponse(
        myReaction: Components.Schemas.CandidateResponse.MyReactionPayload? = nil,
        scheduledDays: [Int32] = []
    ) -> Components.Schemas.CandidateResponse {
        .init(
            address: "강원 강릉시 금성로 21",
            candidateId: CandidateSampleID.candidate,
            dislikeCount: 1,
            likeCount: CandidateSampleCount.likes,
            memo: "닭강정",
            myReaction: myReaction,
            name: "강릉 중앙시장",
            scheduledDays: scheduledDays,
            suggester: .init(memberId: CandidateSampleID.planner, nickname: "여행가는구름")
        )
    }

    static func expectedCandidate(myReaction: PlaceReaction? = nil, scheduledDays: [Int] = []) -> PlaceCandidate {
        PlaceCandidate(
            id: PlaceCandidateID(CandidateSampleID.candidate),
            name: "강릉 중앙시장",
            address: "강원 강릉시 금성로 21",
            memo: "닭강정",
            suggester: CandidateSuggester(memberID: CandidateSampleID.planner, nickname: "여행가는구름"),
            likeCount: Int(CandidateSampleCount.likes),
            dislikeCount: 1,
            myReaction: myReaction,
            scheduledDays: scheduledDays
        )
    }

    static func reactionResponse(
        candidateID: Int64,
        group: Components.Schemas.CandidateReactionResponse.GroupPayload
    ) -> Components.Schemas.CandidateReactionResponse {
        .init(
            candidateId: candidateID,
            dislikeCount: 0,
            group: group,
            likeCount: 0,
            name: "후보",
            reactions: [],
            scheduledDays: []
        )
    }

    static func statusResponse(
        candidates: [Components.Schemas.CandidateReactionResponse]
    ) -> Components.Schemas.ReactionStatusResponse {
        .init(
            candidates: candidates,
            memberCount: CandidateSampleCount.members,
            members: [
                .init(
                    memberId: CandidateSampleID.planner,
                    nickname: "여행가는구름",
                    profile: .init(character: nil, color: "MINT"),
                    reactedCount: CandidateSampleCount.plannerReacted,
                    responded: true
                ),
                .init(
                    memberId: CandidateSampleID.companion,
                    nickname: "바다좋아",
                    profile: .init(character: nil, color: "MINT"),
                    reactedCount: 1,
                    responded: false
                ),
            ],
            respondedMemberCount: 1
        )
    }

    static func errorBody(_ code: String) -> Components.Schemas.ErrorResponse {
        Components.Schemas.ErrorResponse(code: code, message: "")
    }

    static func wrappedByRuntime(_ error: any Error, operationID: String) -> ClientError {
        ClientError(
            operationID: operationID,
            operationInput: operationID,
            causeDescription: "Transport threw an error.",
            underlyingError: error
        )
    }
}

enum CandidateSampleID {
    static let trip: Int64 = 101
    static let candidate: Int64 = 301
    static let planner: Int64 = 7
    static let companion: Int64 = 8
}

enum CandidateStatusCode {
    static let forbidden = 403
}

/// 표본의 수. 테스트는 같은 값을 리터럴로 비교한다.
enum CandidateSampleCount {
    static let likes: Int32 = 2
    static let members: Int32 = 2
    static let plannerReacted: Int32 = 3
}
