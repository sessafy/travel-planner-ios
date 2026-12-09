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
        #expect(state.isMarketingAgreed)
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

    /// 저장을 멈춰 둔 채 불러오기가 끝난다. 응답의 동의 값(false)이 사용자가 고른 값을 덮지 않는다.
    @Test
    func load_whileSavingMarketing_keepsUserChoice() async {
        let response = Fixture.member(isMarketingAgreed: true)
        let repository = SpyMemberRepository(updateMarketingAgreementResult: .success(response))
        let viewModel = MyViewModel(memberRepository: repository)
        await viewModel.load()

        await repository.hold()
        let saving = Task { await viewModel.setMarketingAgreed(true) }
        while await repository.heldUpdateCount == 0 {
            await Task.yield()
        }
        await viewModel.load()

        // 실패해도 아래 release 까지 가도록 #require 대신 #expect 를 쓴다.
        #expect(Fixture.loadedState(viewModel)?.isMarketingAgreed == true)
        await repository.release()
        await saving.value
    }

    /// 불러오기 요청이 나간 뒤 저장이 시작돼 먼저 끝난다. 늦게 온 불러오기 응답(false)이 저장된 값을 덮지 않는다.
    @Test
    func load_responseOlderThanFinishedSave_keepsSavedValue() async throws {
        let response = Fixture.member(isMarketingAgreed: true)
        let repository = SpyMemberRepository(updateMarketingAgreementResult: .success(response))
        let viewModel = MyViewModel(memberRepository: repository)
        await viewModel.load()

        await repository.holdFetchMe()
        let loading = Task { await viewModel.load() }
        while await repository.heldFetchMeCount == 0 {
            await Task.yield()
        }
        await viewModel.setMarketingAgreed(true)
        await repository.releaseFetchMe()
        await loading.value

        let state = try #require(Fixture.loadedState(viewModel))
        #expect(state.isMarketingAgreed)
    }

    @Test
    func setMarketingAgreed_success_sendsValueAndUsesResponse() async throws {
        let response = Fixture.member(isMarketingAgreed: true, nickname: Fixture.respondedNickname)
        let repository = SpyMemberRepository(updateMarketingAgreementResult: .success(response))
        let viewModel = MyViewModel(memberRepository: repository)
        await viewModel.load()

        await viewModel.setMarketingAgreed(true)

        #expect(await repository.marketingAgreements == [true])
        let state = try #require(Fixture.loadedState(viewModel))
        #expect(state.isMarketingAgreed)
        #expect(state.nickname == Fixture.respondedNickname)
        #expect(!viewModel.isSavingMarketing)
        #expect(viewModel.failure == nil)
    }

    @Test
    func setMarketingAgreed_failure_revertsAndSetsFailure() async throws {
        let repository = SpyMemberRepository(updateMarketingAgreementResult: .failure(.unavailable))
        let viewModel = MyViewModel(memberRepository: repository)
        await viewModel.load()

        await viewModel.setMarketingAgreed(true)

        let state = try #require(Fixture.loadedState(viewModel))
        #expect(!state.isMarketingAgreed)
        #expect(viewModel.failure == .marketingNotSaved)
        #expect(!viewModel.isSavingMarketing)
    }

    /// 첫 저장을 저장소에서 멈춰 둔 채 두 번째 호출을 한다.
    @Test
    func setMarketingAgreed_whileSaving_isIgnored() async {
        let response = Fixture.member(isMarketingAgreed: true)
        let repository = SpyMemberRepository(updateMarketingAgreementResult: .success(response))
        let viewModel = MyViewModel(memberRepository: repository)
        await viewModel.load()

        await repository.hold()
        let first = Task { await viewModel.setMarketingAgreed(true) }
        while await repository.heldUpdateCount == 0 {
            await Task.yield()
        }
        #expect(viewModel.isSavingMarketing)
        await viewModel.setMarketingAgreed(false)
        await repository.release()
        await first.value

        #expect(await repository.marketingAgreements == [true])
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

    @Test
    func setMarketingAgreed_beforeLoaded_isIgnored() async {
        let repository = SpyMemberRepository()
        let viewModel = MyViewModel(memberRepository: repository)

        await viewModel.setMarketingAgreed(true)

        #expect(await repository.marketingAgreements.isEmpty)
        #expect(viewModel.phase == .loading)
    }
}

private enum Fixture {
    static let naverNickname = "네이버여행자"
    static let respondedNickname = "응답닉네임"
    /// 번역이 없는 원문 언어(ko)라 키가 그대로 문구다.
    static let naverSummary = "네이버 계정으로 로그인"

    static let naverMember = Member(
        id: Member.sample.id,
        nickname: naverNickname,
        profile: MemberProfile(color: "BLUE", character: "CAP"),
        provider: .naver,
        isMarketingAgreed: true
    )

    static func member(isMarketingAgreed: Bool, nickname: String = Member.sample.nickname) -> Member {
        Member(
            id: Member.sample.id,
            nickname: nickname,
            profile: Member.sample.profile,
            provider: Member.sample.provider,
            isMarketingAgreed: isMarketingAgreed
        )
    }

    @MainActor
    static func loadedState(_ viewModel: MyViewModel) -> MyViewState? {
        guard case let .loaded(state) = viewModel.phase else { return nil }
        return state
    }
}
