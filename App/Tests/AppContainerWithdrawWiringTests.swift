//
//  AppContainerWithdrawWiringTests.swift
//  TravelPlannerTests
//

import Domain
@testable import My
import Testing
@testable import TravelPlanner

/// `withdraw()` 가 My 모듈 안 internal 이라 `@testable import My` 로 부른다.
///
/// 탈퇴는 재동의 신호를 보내지 않는 저장소를 받는다. 화면용 저장소로 바뀌면 약관이 바뀐 회원이 "탈퇴하기"를 누르는 순간
/// 탭이 내려가 탈퇴할 수 없다. 화면 생성이 쓰는 팩토리(`AppContainer.makeWithdrawViewModel`)를 그대로 부른다.
@MainActor
@Suite("AppContainer 탈퇴 배선")
struct AppContainerWithdrawWiringTests {
    @Test("약관 미동의 회원이 탈퇴하면 재동의 신호 없이 탈퇴를 보낸다")
    func withdraw_termsNotAgreed_withdrawsWithoutReagreementSignal() async {
        let (stream, continuation) = AsyncStream<Void>.makeStream()
        let repositories = MemberRepositories(
            base: TermsNotAgreedMemberRepository(),
            requests: (stream, continuation)
        )
        let auth = RecordingAuthRepository()
        let viewModel = AppContainer.makeWithdrawViewModel(
            memberRepositories: repositories,
            authRepository: auth,
            credentialProvider: NoCredentialProvider()
        )

        await viewModel.withdraw()
        continuation.finish()
        var signals = 0
        for await _ in stream {
            signals += 1
        }

        #expect(signals == 0)
        #expect(await auth.withdrawCount == 1)
    }
}

/// 내 정보 조회가 늘 약관 미동의로 실패한다(서버의 403 TERMS_NOT_AGREED).
private struct TermsNotAgreedMemberRepository: MemberRepository {
    func fetchMe() async throws(MemberError) -> Member {
        throw .termsNotAgreed
    }

    func updateProfile(nickname _: String, profile _: MemberProfile) async throws(MemberError) -> Member {
        throw .unavailable
    }
}

/// 탈퇴 호출 수를 센다. 보관한 가입 경로는 없다(토큰 없이 탈퇴).
private actor RecordingAuthRepository: AuthRepository {
    private(set) var withdrawCount = 0

    func signIn(with _: SocialCredential) async throws(AuthError) -> SignInResult {
        .completed
    }

    func signUp(with _: SignupToken, agreements _: [TermsAgreement]) async throws(AuthError) {}

    func signOut() async throws(AuthError) {}

    func withdraw(naverAccessToken _: String?) async throws(AuthError) {
        withdrawCount += 1
    }

    func signedInProvider() async -> SocialProvider? {
        nil
    }

    func sessionStatuses() async -> AsyncStream<SessionStatus> {
        AsyncStream { $0.finish() }
    }
}

/// 카카오·Apple 회원 탈퇴는 자격 증명을 묻지 않는다. 불리면 실패한다.
private struct NoCredentialProvider: SocialCredentialProviding {
    func credential(for _: SocialProvider) async throws(SocialLoginError) -> SocialCredential {
        throw .failed
    }

    func clearLocalTokens() async {}
}
