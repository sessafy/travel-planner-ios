//
//  RemoteTripRepositoryCandidateTests.swift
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

@Suite("RemoteTripRepository 후보")
struct RemoteTripRepositoryCandidateTests {
    private typealias Fixture = CandidateResponseFixture

    private let reporter = SpyDiagnosticReporter()
    private let tripID = TripID(CandidateSampleID.trip)
    private let candidateID = PlaceCandidateID(CandidateSampleID.candidate)

    // MARK: 목록

    @Test("목록 200 을 도메인 후보 목록으로 변환한다")
    func fetchCandidates_ok_mapsList() async throws {
        let response = Components.Schemas.CandidateListResponse(
            candidates: [Fixture.candidateResponse(myReaction: .like, scheduledDays: [1, 3])],
            hiddenCandidateCount: 2
        )
        let repository = makeRepository(StubAPI(getCandidates: .success(.ok(.init(body: .json(response))))))

        let list = try await repository.fetchCandidates(tripID: tripID, sort: .added)

        let expected = Fixture.expectedCandidate(myReaction: .like, scheduledDays: [1, 3])
        #expect(list == PlaceCandidateList(candidates: [expected], hiddenCount: 2))
    }

    @Test("탈퇴한 제안자와 비어 있는 주소·메모·반응은 nil 이다")
    func fetchCandidates_missingOptionals_mapsNil() async throws {
        var candidate = Fixture.candidateResponse()
        candidate.suggester = nil
        candidate.address = nil
        candidate.memo = nil
        let response = Components.Schemas.CandidateListResponse(candidates: [candidate], hiddenCandidateCount: 0)
        let repository = makeRepository(StubAPI(getCandidates: .success(.ok(.init(body: .json(response))))))

        let mapped = try #require(try await repository.fetchCandidates(tripID: tripID, sort: .added).candidates.first)

        #expect(mapped.suggester == nil && mapped.address == nil && mapped.memo == nil && mapped.myReaction == nil)
    }

    @Test("목록 요청은 정렬을 쿼리로 보낸다")
    func fetchCandidates_request_sendsSortQuery() async throws {
        let response = Components.Schemas.CandidateListResponse(candidates: [], hiddenCandidateCount: 0)
        let client = StubAPI(getCandidates: .success(.ok(.init(body: .json(response)))))
        let repository = makeRepository(client)

        _ = try await repository.fetchCandidates(tripID: tripID, sort: .added)

        let inputs = await client.recorder.getCandidatesInputs
        #expect(inputs.map(\.query.sort) == [.added])
        #expect(inputs.map(\.path.tripId) == [CandidateSampleID.trip])
    }

    @Test("목록 404 는 notFound 다")
    func fetchCandidates_notFound_throwsNotFound() async {
        let output = Operations.GetCandidates.Output.notFound(.init(body: .json(Fixture.errorBody("TRIP_NOT_FOUND"))))
        let repository = makeRepository(StubAPI(getCandidates: .success(output)))

        await #expect(throws: TripError.notFound) {
            try await repository.fetchCandidates(tripID: tripID, sort: .added)
        }
    }

    @Test("목록의 문서에 없는 403 은 unavailable 이고 보고하지 않는다")
    func fetchCandidates_undocumented_throwsUnavailableWithoutReport() async {
        let output = Operations.GetCandidates.Output.undocumented(
            statusCode: CandidateStatusCode.forbidden,
            UndocumentedPayload()
        )
        let repository = makeRepository(StubAPI(getCandidates: .success(output)))

        await #expect(throws: TripError.unavailable) {
            try await repository.fetchCandidates(tripID: tripID, sort: .added)
        }
        #expect(reporter.reported.isEmpty)
    }

    @Test("목록 전송 실패는 operation 을 보고하고 unavailable 이다")
    func fetchCandidates_transportFailure_reportsAndThrowsUnavailable() async {
        let failure = Fixture.wrappedByRuntime(URLError(.cannotConnectToHost), operationID: "getCandidates")
        let repository = makeRepository(StubAPI(getCandidates: .failure(failure)))

        await #expect(throws: TripError.unavailable) {
            try await repository.fetchCandidates(tripID: tripID, sort: .added)
        }
        #expect(reporter.reported.map(\.operationID) == ["getCandidates"])
    }

    // MARK: 추가

    @Test("추가 요청은 이름을 다듬고 공백뿐인 주소·메모를 보내지 않는다")
    func addCandidate_request_trimsNameAndDropsBlankOptionals() async throws {
        let client = StubAPI(createCandidate: .success(.created(.init(body: .json(Fixture.candidateResponse())))))
        let repository = makeRepository(client)

        _ = try await repository.addCandidate(
            tripID: tripID,
            PlaceCandidateDraft(name: "  강릉 중앙시장 ", address: "   ", memo: " 닭강정 ")
        )

        let inputs = await client.recorder.createCandidateInputs
        let body = try #require(inputs.first.map { input -> Components.Schemas.CandidateRequest in
            switch input.body {
            case let .json(body):
                body
            }
        })
        #expect(body == Components.Schemas.CandidateRequest(address: nil, memo: "닭강정", name: "강릉 중앙시장"))
    }

    @Test("추가 201 은 만든 후보를 돌려준다")
    func addCandidate_created_returnsCandidate() async throws {
        let client = StubAPI(createCandidate: .success(.created(.init(body: .json(Fixture.candidateResponse())))))
        let repository = makeRepository(client)

        let candidate = try await repository.addCandidate(tripID: tripID, Fixture.draft())

        #expect(candidate == Fixture.expectedCandidate())
    }

    @Test("추가 400 은 invalidInput 이다")
    func addCandidate_badRequest_throwsInvalidInput() async {
        let output = Operations.CreateCandidate.Output.badRequest(.init(body: .json(Fixture.errorBody("BAD_REQUEST"))))
        let repository = makeRepository(StubAPI(createCandidate: .success(output)))

        await #expect(throws: TripError.invalidInput) {
            try await repository.addCandidate(tripID: tripID, Fixture.draft())
        }
    }

    @Test("추가 409 는 alreadyConfirmed 다")
    func addCandidate_conflict_throwsAlreadyConfirmed() async {
        let output = Operations.CreateCandidate.Output.conflict(.init(body: .json(Fixture.errorBody("TRIP_CONFIRMED"))))
        let repository = makeRepository(StubAPI(createCandidate: .success(output)))

        await #expect(throws: TripError.alreadyConfirmed) {
            try await repository.addCandidate(tripID: tripID, Fixture.draft())
        }
    }

    // MARK: 수정

    @Test("수정은 다듬은 값을 보내고 바뀐 후보를 돌려준다")
    func updateCandidate_ok_sendsBodyAndMapsCandidate() async throws {
        let client = StubAPI(updateCandidate: .success(.ok(.init(body: .json(Fixture.candidateResponse())))))
        let repository = makeRepository(client)
        let draft = PlaceCandidateDraft(name: " 강릉 중앙시장 ", address: "  ", memo: "회 먹기")

        let candidate = try await repository.updateCandidate(tripID: tripID, candidateID: candidateID, draft)

        let input = try #require(await client.recorder.updateCandidateInputs.first)
        guard case let .json(body) = input.body else {
            Issue.record("JSON 본문이 아니다")
            return
        }
        #expect(body == .init(address: nil, memo: "회 먹기", name: "강릉 중앙시장"))
        #expect(candidate == Fixture.expectedCandidate())
    }

    @Test("수정 409 는 alreadyConfirmed 다")
    func updateCandidate_conflict_throwsAlreadyConfirmed() async {
        let body = Fixture.errorBody("TRIP_CONFIRMED")
        let output = Operations.UpdateCandidate.Output.conflict(.init(body: .json(body)))
        let repository = makeRepository(StubAPI(updateCandidate: .success(output)))
        let draft = PlaceCandidateDraft(name: "강릉 중앙시장", address: nil, memo: nil)

        await #expect(throws: TripError.alreadyConfirmed) {
            try await repository.updateCandidate(tripID: tripID, candidateID: candidateID, draft)
        }
    }

    @Test("수정 400 은 invalidInput 이다")
    func updateCandidate_badRequest_throwsInvalidInput() async {
        let body = Fixture.errorBody("BAD_REQUEST")
        let output = Operations.UpdateCandidate.Output.badRequest(.init(body: .json(body)))
        let repository = makeRepository(StubAPI(updateCandidate: .success(output)))
        let draft = PlaceCandidateDraft(name: "강릉 중앙시장", address: nil, memo: nil)

        await #expect(throws: TripError.invalidInput) {
            try await repository.updateCandidate(tripID: tripID, candidateID: candidateID, draft)
        }
    }

    @Test("수정 403 NOT_TRIP_PLANNER 는 notPlanner 다")
    func updateCandidate_forbiddenPlanner_throwsNotPlanner() async {
        let body = Fixture.errorBody("NOT_TRIP_PLANNER")
        let output = Operations.UpdateCandidate.Output.forbidden(.init(body: .json(body)))
        let repository = makeRepository(StubAPI(updateCandidate: .success(output)))
        let draft = PlaceCandidateDraft(name: "강릉 중앙시장", address: nil, memo: nil)

        await #expect(throws: TripError.notPlanner) {
            try await repository.updateCandidate(tripID: tripID, candidateID: candidateID, draft)
        }
    }

    @Test("수정 404 CANDIDATE_NOT_FOUND 는 candidateNotFound 다")
    func updateCandidate_candidateNotFound_throwsCandidateNotFound() async {
        let body = Fixture.errorBody("CANDIDATE_NOT_FOUND")
        let output = Operations.UpdateCandidate.Output.notFound(.init(body: .json(body)))
        let repository = makeRepository(StubAPI(updateCandidate: .success(output)))
        let draft = PlaceCandidateDraft(name: "강릉 중앙시장", address: nil, memo: nil)

        await #expect(throws: TripError.candidateNotFound) {
            try await repository.updateCandidate(tripID: tripID, candidateID: candidateID, draft)
        }
    }

    // MARK: 삭제

    @Test("삭제 요청 path 에 여행과 후보가 들어간다")
    func deleteCandidate_request_sendsIDsInPath() async throws {
        let client = StubAPI(deleteCandidate: .success(.noContent(.init())))
        let repository = makeRepository(client)

        try await repository.deleteCandidate(tripID: tripID, candidateID: candidateID)

        let paths = await client.recorder.deleteCandidateInputs.map(\.path)
        #expect(paths == [.init(tripId: CandidateSampleID.trip, candidateId: CandidateSampleID.candidate)])
    }

    @Test("삭제 403 NOT_TRIP_PLANNER 는 notPlanner 다")
    func deleteCandidate_forbiddenPlanner_throwsNotPlanner() async {
        let body = Fixture.errorBody("NOT_TRIP_PLANNER")
        let output = Operations.DeleteCandidate.Output.forbidden(.init(body: .json(body)))
        let repository = makeRepository(StubAPI(deleteCandidate: .success(output)))

        await #expect(throws: TripError.notPlanner) {
            try await repository.deleteCandidate(tripID: tripID, candidateID: candidateID)
        }
    }

    @Test("삭제 403 NOT_TRIP_MEMBER 는 notFound 다")
    func deleteCandidate_forbiddenMember_throwsNotFound() async {
        let body = Fixture.errorBody("NOT_TRIP_MEMBER")
        let output = Operations.DeleteCandidate.Output.forbidden(.init(body: .json(body)))
        let repository = makeRepository(StubAPI(deleteCandidate: .success(output)))

        await #expect(throws: TripError.notFound) {
            try await repository.deleteCandidate(tripID: tripID, candidateID: candidateID)
        }
    }

    @Test("삭제 404 CANDIDATE_NOT_FOUND 는 이미 지워진 것이라 성공이고 candidatesChanged 를 보낸다")
    func deleteCandidate_candidateNotFound_succeedsAndSendsChange() async throws {
        let body = Fixture.errorBody("CANDIDATE_NOT_FOUND")
        let output = Operations.DeleteCandidate.Output.notFound(.init(body: .json(body)))
        let repository = makeRepository(StubAPI(deleteCandidate: .success(output)))
        var changes = await repository.tripChanges().makeAsyncIterator()

        try await repository.deleteCandidate(tripID: tripID, candidateID: candidateID)

        #expect(await changes.next() == .candidatesChanged(tripID))
    }

    @Test("삭제 404 TRIP_NOT_FOUND 는 notFound 다")
    func deleteCandidate_tripNotFound_throwsNotFound() async {
        let output = Operations.DeleteCandidate.Output.notFound(.init(body: .json(Fixture.errorBody("TRIP_NOT_FOUND"))))
        let repository = makeRepository(StubAPI(deleteCandidate: .success(output)))

        await #expect(throws: TripError.notFound) {
            try await repository.deleteCandidate(tripID: tripID, candidateID: candidateID)
        }
    }

    @Test("삭제 409 는 alreadyConfirmed 다")
    func deleteCandidate_conflict_throwsAlreadyConfirmed() async {
        let output = Operations.DeleteCandidate.Output.conflict(.init(body: .json(Fixture.errorBody("TRIP_CONFIRMED"))))
        let repository = makeRepository(StubAPI(deleteCandidate: .success(output)))

        await #expect(throws: TripError.alreadyConfirmed) {
            try await repository.deleteCandidate(tripID: tripID, candidateID: candidateID)
        }
    }

    private func makeRepository(_ client: StubAPI) -> RemoteTripRepository {
        RemoteTripRepository(client: client, reporter: reporter)
    }
}
