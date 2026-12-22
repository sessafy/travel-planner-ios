//
//  RemoteTripRepositoryChangeTests.swift
//  DataTests
//

import Data
import DiagnosticsTesting
import Domain
import Networking
import Testing

/// `RemoteTripRepository.tripChanges()` 가 성공한 변경만, 구독자 모두에게 보내는지.
@Suite("RemoteTripRepository 변경 스트림")
struct RemoteTripRepositoryChangeTests {
    private let tripID = TripID(SampleID.trip)

    @Test("변경이 성공하면 해당 변경 하나를 보낸다")
    func mutations_success_sendChanges() async throws {
        let client = StubAPI(
            createTrip: .success(.created(.init(body: .json(detailResponse())))),
            updateTrip: .success(.ok(.init(body: .json(detailResponse())))),
            deleteTrip: .success(.noContent(.init())),
            leaveTrip: .success(.noContent(.init()))
        )
        let repository = makeRepository(client)
        var changes = await repository.tripChanges().makeAsyncIterator()

        _ = try await repository.createTrip(#require(draft()))
        _ = try await repository.updateTrip(id: tripID, #require(revision()))
        try await repository.deleteTrip(id: tripID)
        try await repository.leaveTrip(id: tripID)

        #expect(await changes.next() == .created(tripID))
        #expect(await changes.next() == .updated(tripID))
        #expect(await changes.next() == .deleted(tripID))
        #expect(await changes.next() == .left(tripID))
    }

    @Test("실패한 변경은 아무것도 보내지 않는다")
    func mutation_failure_sendsNothing() async throws {
        let client = StubAPI(
            deleteTrip: .success(.forbidden(.init(body: .json(errorBody("NOT_TRIP_PLANNER"))))),
            leaveTrip: .success(.noContent(.init()))
        )
        let repository = makeRepository(client)
        var changes = await repository.tripChanges().makeAsyncIterator()

        try? await repository.deleteTrip(id: tripID)
        // 실패 뒤 성공 하나를 보내 다음 값이 그것인지로 "실패는 보내지 않았다" 를 확인한다.
        try await repository.leaveTrip(id: tripID)

        #expect(await changes.next() == .left(tripID))
    }

    /// 첫 요청의 응답을 놓치고 다시 누르면 서버에는 이미 없다. 실패로 두면 여행이 목록에 계속 남는다.
    @Test("이미 없는 여행의 삭제·나가기는 성공으로 보고 변경을 보낸다")
    func deleteAndLeave_tripNotFound_sendChanges() async throws {
        let client = StubAPI(
            deleteTrip: .success(.notFound(.init(body: .json(errorBody("TRIP_NOT_FOUND"))))),
            leaveTrip: .success(.notFound(.init(body: .json(errorBody("TRIP_NOT_FOUND")))))
        )
        let repository = makeRepository(client)
        var changes = await repository.tripChanges().makeAsyncIterator()

        try await repository.deleteTrip(id: tripID)
        try await repository.leaveTrip(id: tripID)

        #expect(await changes.next() == .deleted(tripID))
        #expect(await changes.next() == .left(tripID))
    }

    @Test("이미 멤버가 아닌 여행의 삭제·나가기는 성공으로 보고 변경을 보낸다")
    func deleteAndLeave_notTripMember_sendChanges() async throws {
        let client = StubAPI(
            deleteTrip: .success(.forbidden(.init(body: .json(errorBody("NOT_TRIP_MEMBER"))))),
            leaveTrip: .success(.forbidden(.init(body: .json(errorBody("NOT_TRIP_MEMBER")))))
        )
        let repository = makeRepository(client)
        var changes = await repository.tripChanges().makeAsyncIterator()

        try await repository.deleteTrip(id: tripID)
        try await repository.leaveTrip(id: tripID)

        #expect(await changes.next() == .deleted(tripID))
        #expect(await changes.next() == .left(tripID))
    }

    /// 여행이 없다는 code 가 아니면 지워졌다고 볼 근거가 없다.
    @Test("삭제 404 의 code 를 모르면 notFound 다")
    func deleteTrip_notFoundUnknownCode_throwsNotFound() async {
        let output = Operations.DeleteTrip.Output.notFound(.init(body: .json(errorBody("SOMETHING_NEW"))))
        let repository = makeRepository(StubAPI(deleteTrip: .success(output)))

        await #expect(throws: TripError.notFound) {
            try await repository.deleteTrip(id: tripID)
        }
    }

    @Test("두 구독자가 같은 변경을 받는다")
    func tripChanges_twoSubscribers_bothReceive() async throws {
        let repository = makeRepository(StubAPI(deleteTrip: .success(.noContent(.init()))))
        var first = await repository.tripChanges().makeAsyncIterator()
        var second = await repository.tripChanges().makeAsyncIterator()

        try await repository.deleteTrip(id: tripID)

        #expect(await first.next() == .deleted(tripID))
        #expect(await second.next() == .deleted(tripID))
    }

    private func makeRepository(_ client: StubAPI) -> RemoteTripRepository {
        RemoteTripRepository(client: client, reporter: SpyDiagnosticReporter())
    }

    private func detailResponse() -> Components.Schemas.TripDetailResponse {
        .init(
            endDate: "2026-12-26",
            inviteCode: "K7Q2MX",
            maxMemberCount: 4,
            members: [],
            myRole: .planner,
            region: .init(code: "51150", fullName: "강원 강릉", name: "강릉"),
            startDate: "2026-12-24",
            status: .collecting,
            title: "강릉 바다",
            tripId: SampleID.trip
        )
    }

    private func draft() -> TripDraft? {
        guard let start = LocalDate(year: 2026, month: 12, day: 24),
              let end = LocalDate(year: 2026, month: 12, day: 26)
        else {
            return nil
        }
        return TripDraft(title: nil, regionCode: "51150", startDate: start, endDate: end)
    }

    private func revision() -> TripRevision? {
        draft().map { TripRevision(title: nil, startDate: $0.startDate, endDate: $0.endDate) }
    }

    private func errorBody(_ code: String) -> Components.Schemas.ErrorResponse {
        Components.Schemas.ErrorResponse(code: code, message: "")
    }
}

private enum SampleID {
    static let trip: Int64 = 101
}
