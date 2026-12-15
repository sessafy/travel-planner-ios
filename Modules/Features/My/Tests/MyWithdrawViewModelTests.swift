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

    /// 약관 미동의 회원은 내 정보를 받을 수 없지만 서버는 약관 전 탈퇴를 허용한다.
    /// 로그인 때 보관한 가입 경로가 네이버면 네이버 토큰을 받아 보낸다.
    @Test
    func withdraw_termsNotAgreedStoredNaver_sendsNaverToken() async {
        let auth = SpyAuthRepository(signedInProvider: .naver)
        let credential = SocialCredential.naver(accessToken: Fixture.naverToken)
        let viewModel = MyWithdrawViewModel(
            memberRepository: StubMemberRepository(fetchMeResult: .failure(.termsNotAgreed)),
            authRepository: auth,
            credentialProvider: StubSocialCredentialProvider(results: [.naver: .success(credential)])
        )

        await viewModel.withdraw()

        #expect(await auth.withdrawnNaverAccessTokens == [Fixture.naverToken])
        #expect(viewModel.failure == nil)
    }

    /// 보관한 가입 경로가 카카오면 보낼 토큰이 없다.
    @Test
    func withdraw_termsNotAgreedStoredKakao_sendsNilToken() async {
        let auth = SpyAuthRepository(signedInProvider: .kakao)
        let viewModel = MyWithdrawViewModel(
            memberRepository: StubMemberRepository(fetchMeResult: .failure(.termsNotAgreed)),
            authRepository: auth,
            credentialProvider: StubSocialCredentialProvider(results: [:])
        )

        await viewModel.withdraw()

        #expect(await auth.withdrawnNaverAccessTokens == [nil])
    }

    /// 보관한 가입 경로가 없으면(보관 전 세션) 가입 경로를 몰라 토큰 없이 보낸다.
    @Test
    func withdraw_termsNotAgreedNoStoredProvider_sendsNilTokenWithoutFailure() async {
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

    // MARK: - SDK 토큰 정리

    /// 서버가 연결을 끊었으니 이 기기의 SDK 토큰을 지운다. 남으면 다음 소셜 로그인이 끊긴 토큰으로 실패한다.
    @Test(arguments: [SocialProvider.kakao, .naver, .apple])
    func withdraw_성공_SDK토큰정리한번(provider: SocialProvider) async {
        let credentials = SpySocialCredentialProvider()
        let viewModel = Fixture.viewModel(provider: provider, auth: SpyAuthRepository(), credentials: credentials)

        await viewModel.withdraw()

        #expect(credentials.clearCount == 1)
    }

    /// 가입 경로를 몰라도 탈퇴가 성공하면 정리한다.
    @Test
    func withdraw_약관미동의성공_SDK토큰정리한번() async {
        let credentials = SpySocialCredentialProvider()
        let viewModel = MyWithdrawViewModel(
            memberRepository: StubMemberRepository(fetchMeResult: .failure(.termsNotAgreed)),
            authRepository: SpyAuthRepository(),
            credentialProvider: credentials
        )

        await viewModel.withdraw()

        #expect(credentials.clearCount == 1)
    }

    /// 탈퇴가 실패하면 계정이 남아 있으니 토큰을 그대로 둔다.
    @Test
    func withdraw_서버실패_SDK토큰정리안함() async {
        let credentials = SpySocialCredentialProvider()
        let auth = SpyAuthRepository(withdrawResult: .failure(.unavailable))
        let viewModel = Fixture.viewModel(provider: .kakao, auth: auth, credentials: credentials)

        await viewModel.withdraw()

        #expect(credentials.clearCount == 0)
    }

    @Test(arguments: [SocialLoginError.cancelled, .failed])
    func withdraw_네이버재로그인중단_SDK토큰정리안함(error: SocialLoginError) async {
        let credentials = SpySocialCredentialProvider(results: [.naver: .failure(error)])
        let viewModel = Fixture.viewModel(provider: .naver, auth: SpyAuthRepository(), credentials: credentials)

        await viewModel.withdraw()

        #expect(credentials.clearCount == 0)
    }
}

/// 자격 증명은 스텁에 맡기고 토큰 정리 호출만 센다.
@MainActor
private final class SpySocialCredentialProvider: SocialCredentialProviding {
    private let stub: StubSocialCredentialProvider
    private(set) var clearCount = 0

    init(results: [SocialProvider: Result<SocialCredential, SocialLoginError>] = StubSocialCredentialProvider.defaultResults) {
        stub = StubSocialCredentialProvider(results: results)
    }

    func credential(for provider: SocialProvider) async throws(SocialLoginError) -> SocialCredential {
        try await stub.credential(for: provider)
    }

    func clearLocalTokens() async {
        clearCount += 1
    }
}

private enum Fixture {
    static let naverToken = "naver-access-token"

    @MainActor
    static func viewModel(
        provider: SocialProvider,
        auth: SpyAuthRepository,
        credentials: any SocialCredentialProviding = StubSocialCredentialProvider()
    ) -> MyWithdrawViewModel {
        let member = Member(
            id: Member.sample.id,
            nickname: Member.sample.nickname,
            profile: Member.sample.profile,
            provider: provider
        )
        return MyWithdrawViewModel(
            memberRepository: StubMemberRepository(fetchMeResult: .success(member)),
            authRepository: auth,
            credentialProvider: credentials
        )
    }
}
