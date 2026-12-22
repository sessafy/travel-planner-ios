//
//  RemoteTripRepositoryReactionTests.swift
//  DataTests
//

import Data
import Diagnostics
import DiagnosticsTesting
import Domain
import Foundation
import Networking
import OpenAPIRuntime
import Testing

@Suite("RemoteTripRepository 반응·현황")
struct RemoteTripRepositoryReactionTests {
    private typealias Fixture = CandidateResponseFixture

    private let reporter = SpyDiagnosticReporter()
    private let tripID = TripID(CandidateSampleID.trip)
    private let candidateID = PlaceCandidateID(CandidateSampleID.candidate)

    // MARK: 반응

    @Test("반응 요청 본문에 LIKE·DISLIKE 를 보낸다", arguments: [
        (PlaceReaction.like, Components.Schemas.ReactionRequest._TypePayload.like),
        (PlaceReaction.dislike, Components.Schemas.ReactionRequest._TypePayload.dislike),
    ])
    func setReaction_value_sendsType(
        reaction: PlaceReaction,
        expected: Components.Schemas.ReactionRequest._TypePayload
    ) async throws {
        let client = StubAPI(react: .success(.ok(.init(body: .json(Fixture.candidateResponse())))))
        let repository = makeRepository(client)

        _ = try await repository.setReaction(tripID: tripID, candidateID: candidateID, reaction)

        let types = await client.recorder.reactInputs.map { input in
            switch input.body {
            case let .json(body):
                body._type
            }
        }
        #expect(types == [expected])
    }

    @Test("반응이 nil 이면 반응 취소를 부른다")
    func setReaction_nil_callsCancelReaction() async throws {
        let client = StubAPI(cancelReaction: .success(.ok(.init(body: .json(Fixture.candidateResponse())))))
        let repository = makeRepository(client)

        let candidate = try await repository.setReaction(tripID: tripID, candidateID: candidateID, nil)

        #expect(await client.recorder.cancelReactionInputs.map(\.path.candidateId) == [CandidateSampleID.candidate])
        #expect(candidate == Fixture.expectedCandidate())
    }

    @Test("반응 404 CANDIDATE_NOT_FOUND 는 candidateNotFound 다")
    func setReaction_candidateNotFound_throwsCandidateNotFound() async {
        let output = Operations.React.Output.notFound(.init(body: .json(Fixture.errorBody("CANDIDATE_NOT_FOUND"))))
        let repository = makeRepository(StubAPI(react: .success(output)))

        await #expect(throws: TripError.candidateNotFound) {
            try await repository.setReaction(tripID: tripID, candidateID: candidateID, .like)
        }
    }

    @Test("반응 취소 409 는 alreadyConfirmed 다")
    func setReaction_cancelConflict_throwsAlreadyConfirmed() async {
        let output = Operations.CancelReaction.Output.conflict(.init(body: .json(Fixture.errorBody("TRIP_CONFIRMED"))))
        let repository = makeRepository(StubAPI(cancelReaction: .success(output)))

        await #expect(throws: TripError.alreadyConfirmed) {
            try await repository.setReaction(tripID: tripID, candidateID: candidateID, nil)
        }
    }

    @Test("반응 전송 실패는 operation 을 보고하고 unavailable 이다")
    func setReaction_transportFailure_reportsAndThrowsUnavailable() async {
        let failure = Fixture.wrappedByRuntime(URLError(.cannotConnectToHost), operationID: "react")
        let repository = makeRepository(StubAPI(react: .failure(failure)))

        await #expect(throws: TripError.unavailable) {
            try await repository.setReaction(tripID: tripID, candidateID: candidateID, .like)
        }
        #expect(reporter.reported.map(\.operationID) == ["react"])
    }

    // MARK: 현황

    @Test("현황의 group 다섯 가지를 도메인 묶음으로 바꾼다")
    func fetchReactionStatus_groups_mapsAll() async throws {
        let groups: [Components.Schemas.CandidateReactionResponse.GroupPayload] = [
            .allLike, .majorityLike, .split, .dislike, .none,
        ]
        let response = Fixture.statusResponse(candidates: groups.enumerated().map { index, group in
            Fixture.reactionResponse(candidateID: Int64(index), group: group)
        })
        let repository = makeRepository(StubAPI(getReactionStatus: .success(.ok(.init(body: .json(response))))))

        let status = try await repository.fetchReactionStatus(tripID: tripID)

        #expect(status.candidates.map(\.group) == [.allLike, .majorityLike, .split, .dislike, .none])
    }

    @Test("현황의 멤버별 반응을 후보마다 옮긴다")
    func fetchReactionStatus_reactions_mapsMemberReactions() async throws {
        var candidate = Fixture.reactionResponse(candidateID: CandidateSampleID.candidate, group: .split)
        candidate.reactions = [
            .init(memberId: CandidateSampleID.planner, _type: .like),
            .init(memberId: CandidateSampleID.companion, _type: .dislike),
        ]
        let response = Fixture.statusResponse(candidates: [candidate])
        let repository = makeRepository(StubAPI(getReactionStatus: .success(.ok(.init(body: .json(response))))))

        let status = try await repository.fetchReactionStatus(tripID: tripID)

        #expect(status.candidates.first?.memberReactions == [
            MemberPlaceReaction(memberID: CandidateSampleID.planner, reaction: .like),
            MemberPlaceReaction(memberID: CandidateSampleID.companion, reaction: .dislike),
        ])
    }

    @Test("현황의 인원과 멤버별 응답 여부를 옮긴다")
    func fetchReactionStatus_members_mapsProgress() async throws {
        let response = Fixture.statusResponse(candidates: [])
        let repository = makeRepository(StubAPI(getReactionStatus: .success(.ok(.init(body: .json(response))))))

        let status = try await repository.fetchReactionStatus(tripID: tripID)

        #expect(status.memberCount == 2 && status.respondedMemberCount == 1)
        #expect(status.members == [
            MemberReactionProgress(memberID: CandidateSampleID.planner, reactedCount: 3, hasResponded: true),
            MemberReactionProgress(memberID: CandidateSampleID.companion, reactedCount: 1, hasResponded: false),
        ])
    }

    @Test("현황 404 는 notFound 다")
    func fetchReactionStatus_notFound_throwsNotFound() async {
        let body = Fixture.errorBody("TRIP_NOT_FOUND")
        let output = Operations.GetReactionStatus.Output.notFound(.init(body: .json(body)))
        let repository = makeRepository(StubAPI(getReactionStatus: .success(output)))

        await #expect(throws: TripError.notFound) {
            try await repository.fetchReactionStatus(tripID: tripID)
        }
    }

    // MARK: 변경 알림

    @Test("추가·삭제가 성공하면 candidatesChanged, 반응이 성공하면 reactionChanged 를 보낸다")
    func mutations_success_sendMatchingChange() async throws {
        let client = StubAPI(
            createCandidate: .success(.created(.init(body: .json(Fixture.candidateResponse())))),
            deleteCandidate: .success(.noContent(.init())),
            react: .success(.ok(.init(body: .json(Fixture.candidateResponse()))))
        )
        let repository = makeRepository(client)
        var changes = await repository.tripChanges().makeAsyncIterator()

        _ = try await repository.addCandidate(tripID: tripID, Fixture.draft())
        try await repository.deleteCandidate(tripID: tripID, candidateID: candidateID)
        _ = try await repository.setReaction(tripID: tripID, candidateID: candidateID, .like)

        #expect(await changes.next() == .candidatesChanged(tripID))
        #expect(await changes.next() == .candidatesChanged(tripID))
        #expect(await changes.next() == .reactionChanged(tripID))
    }

    @Test("실패한 변경과 읽기는 알림을 보내지 않는다")
    func failuresAndReads_sendNoChange() async throws {
        let listResponse = Components.Schemas.CandidateListResponse(candidates: [], hiddenCandidateCount: 0)
        let client = StubAPI(
            leaveTrip: .success(.noContent(.init())),
            getCandidates: .success(.ok(.init(body: .json(listResponse)))),
            createCandidate: .success(.conflict(.init(body: .json(Fixture.errorBody("TRIP_CONFIRMED"))))),
            getReactionStatus: .success(.ok(.init(body: .json(Fixture.statusResponse(candidates: [])))))
        )
        let repository = makeRepository(client)
        var changes = await repository.tripChanges().makeAsyncIterator()

        _ = try await repository.fetchCandidates(tripID: tripID, sort: .added)
        _ = try await repository.fetchReactionStatus(tripID: tripID)
        _ = try? await repository.addCandidate(tripID: tripID, Fixture.draft())
        // 뒤따르는 변경 하나로 "앞의 호출은 보내지 않았다" 를 확인한다.
        try await repository.leaveTrip(id: tripID)

        #expect(await changes.next() == .left(tripID))
    }

    private func makeRepository(_ client: StubAPI) -> RemoteTripRepository {
        RemoteTripRepository(client: client, reporter: reporter)
    }
}
