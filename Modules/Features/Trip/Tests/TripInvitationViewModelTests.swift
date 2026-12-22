//
//  TripInvitationViewModelTests.swift
//  TripTests
//

import Domain
import DomainTesting
import Testing
@testable import Trip

@MainActor
@Suite("TripInvitationViewModel")
struct TripInvitationViewModelTests {
    private let code = "K7Q2MX"

    // MARK: 조회

    @Test
    func load_의견받는중_진입() async {
        let viewModel = makeViewModel(StubInvitationRepository())

        await viewModel.load()

        #expect(viewModel.state == .entry(TripInvitationViewState(preview: .fixture(), calendar: TripCalendar.seoul)))
    }

    @Test
    func load_확정된여행_진입() async {
        let preview = InvitationPreview.fixture(phase: .confirmed)
        let viewModel = makeViewModel(StubInvitationRepository(previewResult: .success(preview)))

        await viewModel.load()

        #expect(viewModel.state == .entry(TripInvitationViewState(preview: preview, calendar: TripCalendar.seoul)))
    }

    @Test
    func load_코드를그대로조회() async {
        let repository = StubInvitationRepository()
        let viewModel = makeViewModel(repository)

        await viewModel.load()

        #expect(await repository.previewedCodes == [code])
    }

    @Test(arguments: [
        (InvitationError.notFound, TripInvitationError.invalidLink),
        (.tripDeleted, .tripDeleted),
        (.tripFull, .full),
        (.unavailable, .network),
    ])
    func load_실패_오류화면(error: InvitationError, expected: TripInvitationError) async {
        let viewModel = makeViewModel(StubInvitationRepository(previewResult: .failure(error)))

        await viewModel.load()

        #expect(viewModel.state == .failed(expected))
    }

    @Test
    func load_연결오류뒤다시시도_진입() async {
        let repository = StubInvitationRepository(previewResult: .failure(.unavailable))
        let viewModel = makeViewModel(repository)
        await viewModel.load()
        await repository.setPreviewResult(.success(.fixture()))

        await viewModel.load()

        #expect(viewModel.state == .entry(TripInvitationViewState(preview: .fixture(), calendar: TripCalendar.seoul)))
    }

    @Test
    func load_이미진입_다시조회해최신값으로() async {
        let repository = StubInvitationRepository()
        let viewModel = makeViewModel(repository)
        await viewModel.load()
        let joined = InvitationPreview.fixture(memberCount: TripFixtureValue.memberCount + 1)
        await repository.setPreviewResult(.success(joined))

        await viewModel.load()

        #expect(await repository.previewedCodes == [code, code])
        #expect(viewModel.state == .entry(TripInvitationViewState(preview: joined, calendar: TripCalendar.seoul)))
    }

    @Test
    func load_이미진입_다시조회실패해도진입유지() async {
        let repository = StubInvitationRepository()
        let viewModel = makeViewModel(repository)
        await viewModel.load()
        await repository.setPreviewResult(.failure(.unavailable))

        await viewModel.load()

        #expect(viewModel.state == .entry(TripInvitationViewState(preview: .fixture(), calendar: TripCalendar.seoul)))
        #expect(viewModel.failure == nil)
    }

    @Test
    func load_진입다시조회중참여실패_오류화면을덮지않음() async {
        let repository = StubInvitationRepository(joinResult: .failure(.tripFull))
        let viewModel = makeViewModel(repository)
        await viewModel.load()
        await repository.holdNextPreview()

        let refresh = Task { await viewModel.load() }
        await repository.waitForCalls(count: 2)
        _ = await viewModel.join()
        await repository.releaseHeldPreviews()
        await refresh.value

        #expect(viewModel.state == .failed(.full))
    }

    @Test
    func load_진입다시조회취소됨_화면을바꾸지않음() async {
        let repository = StubInvitationRepository()
        let viewModel = makeViewModel(repository)
        await viewModel.load()
        let entry = viewModel.state
        await repository.holdNextPreview()
        await repository.setPreviewResult(.success(.fixture(memberCount: TripFixtureValue.memberCount + 1)))

        let refresh = Task { await viewModel.load() }
        await repository.waitForCalls(count: 2)
        refresh.cancel()
        await repository.releaseHeldPreviews()
        await refresh.value

        #expect(viewModel.state == entry)
    }

    @Test
    func load_확정참여뒤_다시조회하지않음() async {
        let detail = TripDetail.fixture(phase: .confirmed, myRole: .companion)
        let repository = StubInvitationRepository(joinResult: .success(detail))
        let viewModel = makeViewModel(repository)
        await viewModel.load()
        _ = await viewModel.join()

        await viewModel.load()

        #expect(await repository.previewedCodes == [code])
        #expect(viewModel.state == .joinedConfirmed(TripCompanionScheduleViewState(
            detail: detail,
            schedule: .fixture(),
            calendar: TripCalendar.seoul
        )))
    }

    @Test
    func load_취소됨_상태를바꾸지않음() async {
        let viewModel = makeViewModel(StubInvitationRepository(previewResult: .failure(.unavailable)))

        let task = Task { await viewModel.load() }
        task.cancel()
        await task.value

        #expect(viewModel.state == .loading)
    }

    // MARK: 이미 참여한 여행

    @Test
    func load_이미참여한여행_진입없이alreadyJoined() async {
        let viewModel = makeViewModel(StubInvitationRepository(), trips: StubTripRepository())

        await viewModel.load()

        #expect(viewModel.state == .alreadyJoined(TripID(TripFixtureValue.trip)))
    }

    @Test
    func load_이미참여한여행뒤다시부름_조회하지않음() async {
        let repository = StubInvitationRepository()
        let viewModel = makeViewModel(repository, trips: StubTripRepository())
        await viewModel.load()

        await viewModel.load()

        #expect(await repository.previewedCodes == [code])
        #expect(viewModel.state == .alreadyJoined(TripID(TripFixtureValue.trip)))
    }

    @Test
    func load_참여여부확인실패_연결오류() async {
        let trips = StubTripRepository(fetchTripResult: .failure(.unavailable))
        let viewModel = makeViewModel(StubInvitationRepository(), trips: trips)

        await viewModel.load()

        #expect(viewModel.state == .failed(.network))
    }

    // MARK: 참여

    @Test
    func join_의견받는중_반응화면결과와진입유지() async {
        let viewModel = makeViewModel(StubInvitationRepository())
        await viewModel.load()
        let entry = viewModel.state

        let result = await viewModel.join()

        #expect(result == .reactions(TripID(TripFixtureValue.trip)))
        #expect(viewModel.state == entry)
    }

    @Test(arguments: [
        (InvitationError.tripFull, TripInvitationError.full),
        (.tripDeleted, .tripDeleted),
        (.notFound, .invalidLink),
    ])
    func join_참여불가_오류화면(error: InvitationError, expected: TripInvitationError) async {
        let viewModel = makeViewModel(StubInvitationRepository(joinResult: .failure(error)))
        await viewModel.load()

        let result = await viewModel.join()

        #expect(result == nil)
        #expect(viewModel.state == .failed(expected))
    }

    @Test
    func join_연결실패_진입유지하고알림() async {
        let viewModel = makeViewModel(StubInvitationRepository(joinResult: .failure(.unavailable)))
        await viewModel.load()
        let entry = viewModel.state

        let result = await viewModel.join()

        #expect(result == nil)
        #expect(viewModel.state == entry)
        #expect(viewModel.failure == .network)
    }

    @Test
    func join_진행중다시부름_무시() async {
        let repository = StubInvitationRepository()
        let viewModel = makeViewModel(repository)
        await viewModel.load()
        await repository.holdNextJoin()

        let first = Task { await viewModel.join() }
        await repository.waitForCalls(count: 2)
        let second = await viewModel.join()
        await repository.releaseHeldJoins()
        _ = await first.value

        #expect(second == nil)
        #expect(await repository.joinedCodes == [code])
    }

    @Test
    func join_진행중_isJoining() async {
        let repository = StubInvitationRepository()
        let viewModel = makeViewModel(repository)
        await viewModel.load()
        await repository.holdNextJoin()

        let task = Task { await viewModel.join() }
        await repository.waitForCalls(count: 2)
        let isJoiningDuringRequest = viewModel.isJoining
        await repository.releaseHeldJoins()
        _ = await task.value

        #expect(isJoiningDuringRequest)
        #expect(!viewModel.isJoining)
    }

    @Test
    func join_진입화면아님_요청하지않음() async {
        let repository = StubInvitationRepository(previewResult: .failure(.notFound))
        let viewModel = makeViewModel(repository)
        await viewModel.load()

        let result = await viewModel.join()

        #expect(result == nil)
        #expect(await repository.joinedCodes.isEmpty)
    }

    private func makeViewModel(
        _ repository: StubInvitationRepository,
        trips: StubTripRepository = StubTripRepository(fetchTripResult: .failure(.notFound))
    ) -> TripInvitationViewModel {
        TripInvitationViewModel(
            code: code,
            invitationRepository: repository,
            tripRepository: trips,
            scheduleRepository: StubScheduleRepository(),
            calendar: TripCalendar.seoul
        )
    }
}
