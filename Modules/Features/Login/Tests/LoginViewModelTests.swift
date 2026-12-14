//
//  LoginViewModelTests.swift
//  LoginTests
//

import Domain
import DomainTesting
@testable import Login
import LoginInterface
import Testing

@MainActor
@Suite("로그인 ViewModel")
struct LoginViewModelTests {
    @Test
    func signIn_completed_onSignedIn한번() async {
        let recorder = CallbackRecorder()
        let viewModel = Self.makeViewModel(signInResult: .success(.completed), recorder: recorder)

        await viewModel.signIn(with: .apple)

        #expect(recorder.signedInCount == 1)
    }

    @Test
    func signIn_signupRequired_가입목적으로약관요청() async {
        let recorder = CallbackRecorder()
        let token = SignupToken("signup-1")
        let viewModel = Self.makeViewModel(signInResult: .success(.signupRequired(token)), recorder: recorder)

        await viewModel.signIn(with: .kakao)

        #expect(recorder.termsPurposes == [.signUp(signupToken: token.rawValue)])
    }

    @Test
    func signIn_termsAgreementRequired_재동의목적으로약관요청() async {
        let recorder = CallbackRecorder()
        let viewModel = Self.makeViewModel(signInResult: .success(.termsAgreementRequired), recorder: recorder)

        await viewModel.signIn(with: .naver)

        #expect(recorder.termsPurposes == [.reagreement])
    }

    @Test
    func signIn_withdrawnMember_탈퇴계정알림() async {
        let recorder = CallbackRecorder()
        let viewModel = Self.makeViewModel(signInResult: .failure(.withdrawnMember), recorder: recorder)

        await viewModel.signIn(with: .apple)

        #expect(recorder.withdrawnCount == 1)
        #expect(viewModel.failure == nil)
    }

    /// 사용자가 직접 그만둔 것이라 아무 안내 없이 로그인 화면에 머문다.
    @Test
    func signIn_소셜로그인취소_안내와콜백없음() async {
        let recorder = CallbackRecorder()
        let viewModel = Self.makeViewModel(credential: .failure(.cancelled), recorder: recorder)

        await viewModel.signIn(with: .apple)

        #expect(viewModel.failure == nil)
        #expect(recorder.isEmpty)
    }

    @Test
    func signIn_앱키없음_설정안됨실패() async {
        let viewModel = Self.makeViewModel(credential: .failure(.notConfigured), recorder: CallbackRecorder())

        await viewModel.signIn(with: .apple)

        #expect(viewModel.failure == .notConfigured)
    }

    @Test
    func signIn_서버사용불가_다시시도실패() async {
        let recorder = CallbackRecorder()
        let viewModel = Self.makeViewModel(signInResult: .failure(.unavailable), recorder: recorder)

        await viewModel.signIn(with: .apple)

        #expect(viewModel.failure == .retryable)
        #expect(recorder.isEmpty)
    }

    /// 취소가 아닌 실패는 모두 다시 시도 안내를 보인다. 취소처럼 조용히 끝나면 사용자는 이유를 모른다.
    @Test(arguments: [
        RetryableCase(credential: .failure(.failed)),
        RetryableCase(signInResult: .failure(.socialAuthenticationFailed)),
        RetryableCase(signInResult: .failure(.signupTokenExpired)),
        RetryableCase(signInResult: .failure(.alreadySignedUp)),
        RetryableCase(signInResult: .failure(.requiredTermsNotAgreed)),
    ])
    func signIn_취소아닌실패_다시시도실패(testCase: RetryableCase) async {
        let recorder = CallbackRecorder()
        let viewModel = Self.makeViewModel(
            credential: testCase.credential,
            signInResult: testCase.signInResult,
            recorder: recorder
        )

        await viewModel.signIn(with: .apple)

        #expect(viewModel.failure == .retryable)
        #expect(recorder.isEmpty)
    }

    @Test
    func signIn_끝나면_진행표시해제() async {
        let viewModel = Self.makeViewModel(signInResult: .success(.completed), recorder: CallbackRecorder())

        await viewModel.signIn(with: .apple)

        #expect(viewModel.signingInOption == nil)
    }

    /// 연타로 요청이 두 번 나가면 안 된다. 첫 로그인이 자격 증명을 기다리는 동안 두 번째 호출은 무시한다.
    @Test
    func signIn_진행중두번째호출_무시() async {
        let provider = SuspendingCredentialProvider()
        let viewModel = LoginViewModel(
            authRepository: StubAuthRepository(),
            credentialProvider: provider,
            onSignedIn: {},
            onTermsRequired: { _ in },
            onWithdrawnMember: {}
        )
        let first = Task { await viewModel.signIn(with: .apple) }
        await provider.waitForCall()

        await viewModel.signIn(with: .kakao)

        #expect(provider.callCount == 1)
        #expect(viewModel.signingInOption == .apple)
        provider.resume(with: .apple(identityToken: "id", authorizationCode: "code"))
        await first.value
    }

    private static func makeViewModel(
        credential: Result<SocialCredential, SocialLoginError> = .success(.kakao(accessToken: "token")),
        signInResult: Result<SignInResult, AuthError> = .success(.completed),
        recorder: CallbackRecorder
    ) -> LoginViewModel {
        LoginViewModel(
            authRepository: StubAuthRepository(signInResult: signInResult),
            credentialProvider: StubSocialCredentialProvider(results: [
                .kakao: credential, .naver: credential, .apple: credential,
            ]),
            onSignedIn: { recorder.signedInCount += 1 },
            onTermsRequired: { recorder.termsPurposes.append($0) },
            onWithdrawnMember: { recorder.withdrawnCount += 1 }
        )
    }
}

/// ViewModel 이 부른 콜백을 기록한다.
@MainActor
private final class CallbackRecorder {
    var signedInCount = 0
    var termsPurposes: [TermsAgreementPurpose] = []
    var withdrawnCount = 0

    var isEmpty: Bool {
        signedInCount == 0 && termsPurposes.isEmpty && withdrawnCount == 0
    }
}

/// 부르면 `resume(with:)` 까지 돌려주지 않는 자격 증명 제공자. 로그인 진행 중 상태를 만든다.
@MainActor
private final class SuspendingCredentialProvider: SocialCredentialProviding {
    private(set) var callCount = 0
    private var pending: CheckedContinuation<SocialCredential, Never>?
    private let calls: AsyncStream<Void>
    private let callsContinuation: AsyncStream<Void>.Continuation

    init() {
        (calls, callsContinuation) = AsyncStream<Void>.makeStream()
    }

    func credential(for _: SocialProvider) async throws(SocialLoginError) -> SocialCredential {
        callCount += 1
        callsContinuation.yield()
        return await withCheckedContinuation { pending = $0 }
    }

    func clearLocalTokens() async {}

    /// 첫 호출이 올 때까지 기다린다.
    func waitForCall() async {
        var iterator = calls.makeAsyncIterator()
        _ = await iterator.next()
    }

    func resume(with credential: SocialCredential) {
        pending?.resume(returning: credential)
        pending = nil
    }
}

/// 다시 시도 안내로 끝나야 하는 실패 하나.
struct RetryableCase: Sendable, CustomTestStringConvertible {
    var credential: Result<SocialCredential, SocialLoginError> = .success(.kakao(accessToken: "token"))
    var signInResult: Result<SignInResult, AuthError> = .success(.completed)

    var testDescription: String {
        "credential: \(credential), signIn: \(signInResult)"
    }
}
