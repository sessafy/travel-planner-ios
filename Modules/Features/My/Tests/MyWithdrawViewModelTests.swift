//
//  MyWithdrawViewModelTests.swift
//  MyTests
//

import Domain
import DomainTesting
@testable import My
import Testing

/// 스파이를 멈춰 두고 `while await spy.held…Count == 0` 로 기다리는 테스트가 있다.
/// 조건이 끝내 충족되지 않으면 멈추지 않고 실패하도록 시간 제한을 둔다.
@MainActor
@Suite("회원 탈퇴 ViewModel", .timeLimit(.minutes(1)))
struct MyWithdrawViewModelTests {
    @Test
    func withdraw_kakaoMember_sendsNilToken() async {
        let auth = SpyAuthRepository()
        let viewModel = Fixture.viewModel(provider: .kakao, auth: auth)

        await viewModel.withdraw()

        #expect(await auth.withdrawnNaverAccessTokens == [nil])
        #expect(viewModel.failure == nil)
        #expect(!viewModel.isWithdrawing)
    }

    @Test
    func withdraw_naverMember_sendsSDKToken() async {
        let auth = SpyAuthRepository()
        let credential = SocialCredential.naver(accessToken: Fixture.naverToken)
        let credentials = StubSocialCredentialProvider(results: [.naver: .success(credential)])
        let viewModel = Fixture.viewModel(provider: .naver, auth: auth, credentials: credentials)

        await viewModel.withdraw()

        #expect(await auth.withdrawnNaverAccessTokens == [Fixture.naverToken])
        #expect(viewModel.failure == nil)
    }

    @Test
    func withdraw_naverCancelled_doesNotCallServer_andNoFailure() async {
        let auth = SpyAuthRepository()
        let credentials = StubSocialCredentialProvider(results: [.naver: .failure(.cancelled)])
        let viewModel = Fixture.viewModel(provider: .naver, auth: auth, credentials: credentials)

        await viewModel.withdraw()

        #expect(await auth.withdrawnNaverAccessTokens.isEmpty)
        #expect(viewModel.failure == nil)
        #expect(!viewModel.isWithdrawing)
    }

    @Test(arguments: [SocialLoginError.failed, .notConfigured])
    func withdraw_naverFailed_setsFailure_andDoesNotCallServer(error: SocialLoginError) async {
        let auth = SpyAuthRepository()
        let credentials = StubSocialCredentialProvider(results: [.naver: .failure(error)])
        let viewModel = Fixture.viewModel(provider: .naver, auth: auth, credentials: credentials)

        await viewModel.withdraw()

        #expect(await auth.withdrawnNaverAccessTokens.isEmpty)
        #expect(viewModel.failure == .retryable)
    }

    @Test
    func withdraw_naverAdapterReturnsOtherCredential_setsFailure() async {
        let auth = SpyAuthRepository()
        let credential = SocialCredential.kakao(accessToken: Fixture.naverToken)
        let credentials = StubSocialCredentialProvider(results: [.naver: .success(credential)])
        let viewModel = Fixture.viewModel(provider: .naver, auth: auth, credentials: credentials)

        await viewModel.withdraw()

        #expect(await auth.withdrawnNaverAccessTokens.isEmpty)
        #expect(viewModel.failure == .retryable)
    }

    /// 약관 미동의 회원은 내 정보를 받을 수 없지만 서버는 약관 전 탈퇴를 허용한다. 가입 경로를 몰라 토큰 없이 보낸다.
    @Test
    func withdraw_termsNotAgreed_sendsNilTokenWithoutFailure() async {
        let auth = SpyAuthRepository()
        let viewModel = MyWithdrawViewModel(
            memberRepository: StubMemberRepository(fetchMeResult: .failure(.termsNotAgreed)),
            authRepository: auth,
            credentialProvider: StubSocialCredentialProvider(results: [:])
        )

        await viewModel.withdraw()

        #expect(await auth.withdrawnNaverAccessTokens == [nil])
        #expect(viewModel.failure == nil)
    }

    /// 첫 탈퇴를 저장소에서 멈춰 둔 채 다시 누른다.
    @Test
    func withdraw_whileWithdrawing_isIgnored() async {
        let auth = SpyAuthRepository()
        let viewModel = Fixture.viewModel(provider: .kakao, auth: auth)

        await auth.hold()
        let first = Task { await viewModel.withdraw() }
        while await auth.heldWithdrawalCount == 0 {
            await Task.yield()
        }
        #expect(viewModel.isWithdrawing)
        await viewModel.withdraw()
        await auth.release()
        await first.value

        #expect(await auth.withdrawnNaverAccessTokens == [nil])
    }

    @Test
    func withdraw_fetchMeFailure_setsFailure() async {
        let auth = SpyAuthRepository()
        let viewModel = MyWithdrawViewModel(
            memberRepository: StubMemberRepository(fetchMeResult: .failure(.unavailable)),
            authRepository: auth,
            credentialProvider: StubSocialCredentialProvider()
        )

        await viewModel.withdraw()

        #expect(await auth.withdrawnNaverAccessTokens.isEmpty)
        #expect(viewModel.failure == .retryable)
    }

    @Test
    func withdraw_serverFailure_setsFailure() async {
        let auth = SpyAuthRepository(withdrawResult: .failure(.unavailable))
        let viewModel = Fixture.viewModel(provider: .apple, auth: auth)

        await viewModel.withdraw()

        #expect(await auth.withdrawnNaverAccessTokens == [nil])
        #expect(viewModel.failure == .retryable)
        #expect(!viewModel.isWithdrawing)
    }
}

private enum Fixture {
    static let naverToken = "naver-access-token"

    @MainActor
    static func viewModel(
        provider: SocialProvider,
        auth: SpyAuthRepository,
        credentials: StubSocialCredentialProvider = StubSocialCredentialProvider()
    ) -> MyWithdrawViewModel {
        let member = Member(
            id: Member.sample.id,
            nickname: Member.sample.nickname,
            profile: Member.sample.profile,
            provider: provider,
            isMarketingAgreed: Member.sample.isMarketingAgreed
        )
        return MyWithdrawViewModel(
            memberRepository: StubMemberRepository(fetchMeResult: .success(member)),
            authRepository: auth,
            credentialProvider: credentials
        )
    }
}
