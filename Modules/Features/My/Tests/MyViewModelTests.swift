//
//  MyViewModelTests.swift
//  MyTests
//

import Domain
import DomainTesting
@testable import My
import Testing

/// 스파이를 멈춰 두고 `while await spy.held…Count == 0` 로 기다리는 테스트가 있다.
/// 조건이 끝내 충족되지 않으면 멈추지 않고 실패하도록 시간 제한을 둔다.
@MainActor
@Suite("마이 루트 ViewModel", .timeLimit(.minutes(1)))
struct MyViewModelTests {
    @Test
    func load_success_isLoadedWithMemberValues() async throws {
        let repository = StubMemberRepository(fetchMeResult: .success(Fixture.naverMember))
        let viewModel = MyViewModel(memberRepository: repository)

        await viewModel.load()

        let state = try #require(Fixture.loadedState(viewModel))
        #expect(state.nickname == Fixture.naverMember.nickname)
        #expect(state.avatar == .character(.cap))
        #expect(state.accountSummary == Fixture.naverSummary)
    }

    @Test
    func load_failure_isFailed() async {
        let viewModel = MyViewModel(memberRepository: StubMemberRepository(fetchMeResult: .failure(.unavailable)))

        await viewModel.load()

        #expect(viewModel.phase == .failed)
    }

    @Test
    func load_termsNotAgreed_isFailed() async {
        let viewModel = MyViewModel(memberRepository: StubMemberRepository(fetchMeResult: .failure(.termsNotAgreed)))

        await viewModel.load()

        #expect(viewModel.phase == .failed)
    }

    @Test
    func load_failureAfterLoaded_keepsLoadedState() async {
        let repository = SpyMemberRepository()
        let viewModel = MyViewModel(memberRepository: repository)
        await viewModel.load()
        let loaded = viewModel.phase

        await repository.setFetchMeResult(.failure(.unavailable))
        await viewModel.load()

        #expect(viewModel.phase == loaded)
    }

    @Test
    func load_againAfterUpdate_showsNewValues() async throws {
        let repository = SpyMemberRepository()
        let viewModel = MyViewModel(memberRepository: repository)
        await viewModel.load()

        await repository.setFetchMeResult(.success(Fixture.naverMember))
        await viewModel.load()

        let state = try #require(Fixture.loadedState(viewModel))
        #expect(state.nickname == Fixture.naverMember.nickname)
        #expect(await repository.fetchMeCount == 2)
    }

    @Test
    func load_afterFailedRetrySuccess_isLoaded() async {
        let repository = SpyMemberRepository(fetchMeResult: .failure(.unavailable))
        let viewModel = MyViewModel(memberRepository: repository)
        await viewModel.load()
        #expect(viewModel.phase == .failed)

        await repository.setFetchMeResult(.success(.sample))
        await viewModel.load()

        #expect(viewModel.phase == .loaded(MyViewState(member: .sample)))
    }

    /// 첫 불러오기 중 화면이 사라져 `.task` 가 취소된다. 실패 화면으로 바꾸지 않는다.
    @Test
    func load_cancelled_staysLoading() async {
        let repository = SpyMemberRepository(fetchMeResult: .failure(.unavailable))
        let viewModel = MyViewModel(memberRepository: repository)

        await repository.holdFetchMe()
        let loading = Task { await viewModel.load() }
        while await repository.heldFetchMeCount == 0 {
            await Task.yield()
        }
        loading.cancel()
        await repository.releaseFetchMe()
        await loading.value

        #expect(viewModel.phase == .loading)
    }
}

private enum Fixture {
    static let naverNickname = "네이버여행자"
    /// 번역이 없는 원문 언어(ko)라 키가 그대로 문구다.
    static let naverSummary = "네이버 계정으로 로그인"

    static let naverMember = Member(
        id: Member.sample.id,
        nickname: naverNickname,
        profile: MemberProfile(color: "BLUE", character: "CAP"),
        provider: .naver
    )

    @MainActor
    static func loadedState(_ viewModel: MyViewModel) -> MyViewState? {
        guard case let .loaded(state) = viewModel.phase else { return nil }
        return state
    }
}
