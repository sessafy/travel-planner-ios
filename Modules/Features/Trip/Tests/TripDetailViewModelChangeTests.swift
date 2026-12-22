//
//  TripDetailViewModelChangeTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

/// 변경 알림 뒤에 필요한 것만 다시 읽는다.
@MainActor
@Suite("TripDetailViewModel 변경 알림의 다시 읽기 범위")
struct TripDetailViewModelChangeTests {
    /// 읽기 종류별 호출 수.
    private struct Reads: Equatable {
        var trip = 0
        var candidates = 0
        var status = 0
        var schedule = 0
    }

    private let id = TripID(TripFixtureValue.trip)
    private let trips = StubTripRepository(fetchTripResult: .success(.fixture(myRole: .companion)))
    private let candidates = StubCandidateRepository()
    private let schedules = StubScheduleRepository()

    @Test
    func observeChanges_반응변경_후보와현황만읽는다() async {
        await expectReads(after: .reactionChanged(id), Reads(trip: 1, candidates: 2, status: 2, schedule: 1))
    }

    @Test
    func observeChanges_후보변경_여행은읽지않는다() async {
        await expectReads(after: .candidatesChanged(id), Reads(trip: 1, candidates: 2, status: 2, schedule: 2))
    }

    @Test
    func observeChanges_일정변경_새후보의반응이비지않게현황도읽는다() async {
        await expectReads(after: .scheduleChanged(id), Reads(trip: 1, candidates: 2, status: 2, schedule: 2))
    }

    @Test
    func observeChanges_여행수정_모두읽는다() async {
        await expectReads(after: .updated(id), Reads(trip: 2, candidates: 2, status: 2, schedule: 2))
    }

    @Test
    func observeChanges_반응변경_읽지않은부분은그대로둔다() async throws {
        await stubAllReacted()
        let viewModel = makeViewModel()
        await viewModel.load()
        let before = try #require(loadedState(viewModel))

        await observe(viewModel, .reactionChanged(id))

        let after = try #require(loadedState(viewModel))
        #expect(after.title == before.title)
        #expect(after.scheduleDays == before.scheduleDays)
    }

    @Test
    func observeChanges_새로고침을밀어냄_새로고침몫까지읽는다() async throws {
        await stubAllReacted()
        let viewModel = makeViewModel()
        await viewModel.load()
        await trips.holdNextRead()
        let pulled = Task { await viewModel.refresh() }
        await trips.waitForCalls(count: 2)
        await trips.setFetchTripResult(.success(.fixture(title: "새 이름", myRole: .companion)))

        await observe(viewModel, .reactionChanged(id))
        await trips.releaseHeldReads()
        await pulled.value

        #expect(try #require(loadedState(viewModel)).title == "새 이름")
    }

    @Test
    func observeChanges_앞선읽기가실패_다음읽기가이어받는다() async throws {
        await stubAllReacted()
        let viewModel = makeViewModel()
        await viewModel.load()
        await trips.setFetchTripResult(.failure(.unavailable))
        await viewModel.load()
        await trips.setFetchTripResult(.success(.fixture(title: "새 이름", myRole: .companion)))

        await observe(viewModel, .reactionChanged(id))

        #expect(try #require(loadedState(viewModel)).title == "새 이름")
    }

    @Test
    func observeChanges_후보반응이먼저보이는동안_읽지않는다() async throws {
        await stubPartlyReacted()
        let viewModel = makeViewModel()
        await viewModel.load()
        try #require(viewModel.pendingReaction != nil)

        await observe(viewModel, .reactionChanged(id), .reactionChanged(id))

        #expect(await reads() == Reads(trip: 1, candidates: 1, status: 1, schedule: 1))
    }

    @Test
    func load_후보반응이먼저보이는동안재진입_읽지않는다() async throws {
        await stubPartlyReacted()
        let viewModel = makeViewModel()
        await viewModel.load()
        try #require(viewModel.pendingReaction != nil)

        await viewModel.load()

        #expect(await reads() == Reads(trip: 1, candidates: 1, status: 1, schedule: 1))
    }

    @Test
    func observeChanges_반응읽는중순서저장까지끝남_새순서를유지() async throws {
        await stubAllReacted()
        let viewModel = makeViewModel()
        await viewModel.load()
        let newOrder = try #require(firstDayOrder(viewModel)).reversed() as [ScheduleItemID]
        await candidates.holdNextFetch()
        let observing = Task { await observe(viewModel, .reactionChanged(id)) }
        // 처음 읽기의 후보·현황 다음, 붙잡힌 후보 읽기까지.
        await candidates.waitForCalls(count: 3)

        await viewModel.startReorder(day: 1, itemIDs: newOrder)?.value
        await candidates.releaseHeldFetches()
        await observing.value

        #expect(firstDayOrder(viewModel) == newOrder)
    }

    @Test
    func observeChanges_순서저장중에시작한읽기가저장뒤에끝남_새순서를유지() async throws {
        await stubAllReacted()
        let viewModel = makeViewModel()
        await viewModel.load()
        let newOrder = try #require(firstDayOrder(viewModel)).reversed() as [ScheduleItemID]
        await schedules.holdNextWrite()
        let reordering = viewModel.startReorder(day: 1, itemIDs: newOrder)
        await schedules.waitForCalls(count: 2)
        await candidates.holdNextFetch()
        let observing = Task { await observe(viewModel, .reactionChanged(id)) }
        await candidates.waitForCalls(count: 3)

        await schedules.releaseHeldWrites()
        await reordering?.value
        await candidates.releaseHeldFetches()
        await observing.value

        #expect(firstDayOrder(viewModel) == newOrder)
    }

    /// 상세를 연 뒤 `change` 를 보내고, 처음 읽기까지 더한 호출 수를 본다.
    private func expectReads(
        after change: TripChange,
        _ expected: Reads,
        sourceLocation: SourceLocation = #_sourceLocation
    ) async {
        await stubAllReacted()
        let viewModel = makeViewModel()
        await viewModel.load()

        await observe(viewModel, change)

        #expect(await reads() == expected, sourceLocation: sourceLocation)
    }

    /// 변경을 보내고 다 처리할 때까지 기다린다.
    private func observe(_ viewModel: TripDetailViewModel, _ changes: TripChange...) async {
        let observing = Task { await viewModel.observeChanges() }
        await trips.waitForSubscribers(count: 1)
        for change in changes {
            await trips.send(change)
        }
        await trips.finishChanges()
        await observing.value
    }

    private func reads() async -> Reads {
        var reads = Reads()
        reads.trip = await trips.calls.count { $0 == .fetchTrip(id) }
        reads.candidates = await candidates.calls.count { $0 == .fetchCandidates(id, .added) }
        reads.status = await candidates.calls.count { $0 == .fetchReactionStatus(id) }
        reads.schedule = await schedules.calls.count { $0 == .fetchSchedule(id) }
        return reads
    }

    private func stubAllReacted() async {
        await candidates.setFetchCandidatesResult(.success(.fixture(candidates: [.fixture(myReaction: .like)])))
    }

    private func stubPartlyReacted() async {
        await candidates.setFetchCandidatesResult(.success(.fixture(candidates: [
            .fixture(myReaction: .like),
            .fixture(id: PlaceCandidateID(TripFixtureValue.secondCandidate)),
        ])))
    }

    private func loadedState(_ viewModel: TripDetailViewModel) -> TripDetailViewState? {
        guard case let .loaded(state, _) = viewModel.state else { return nil }
        return state
    }

    private func firstDayOrder(_ viewModel: TripDetailViewModel) -> [ScheduleItemID]? {
        loadedState(viewModel)?.scheduleDays.first?.places.map(\.id)
    }

    private func makeViewModel() -> TripDetailViewModel {
        TripDetailViewModel(
            id: id,
            tripRepository: trips,
            candidateRepository: candidates,
            scheduleRepository: schedules,
            calendar: TripCalendar.seoul,
            today: { .fixture(2026, 12, 9) },
            onClosed: {}
        )
    }
}
