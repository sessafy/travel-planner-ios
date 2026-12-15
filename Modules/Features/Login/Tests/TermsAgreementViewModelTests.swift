//
//  TermsAgreementViewModelTests.swift
//  LoginTests
//

import Domain
import DomainTesting
import Foundation
@testable import Login
import LoginInterface
import Testing

@MainActor
@Suite("약관 동의 ViewModel")
struct TermsAgreementViewModelTests {
    private let signUp = TermsAgreementPurpose.signUp(signupToken: "signup-1")

    @Test
    func load_성공_약관을항목으로매핑() async throws {
        let viewModel = makeViewModel(terms: SpyTermsRepository(terms: Terms.samples))

        await viewModel.load()

        let selection = try #require(viewModel.loadedSelection)
        #expect(selection.items == Terms.samples.map {
            TermsAgreementItem(id: String($0.id), title: $0.title, isRequired: $0.isRequired, detailURL: $0.contentURL)
        })
    }

    /// 만 14세 확인처럼 볼 내용이 없는 약관에 "보기"가 보이면 눌러도 아무것도 없다.
    @Test
    func load_내용주소없음_보기숨김() async throws {
        let ageCheck = Terms(id: 9, kind: .age14, title: "만 14세", version: 1, isRequired: true, contentURL: nil)
        let viewModel = makeViewModel(terms: SpyTermsRepository(terms: [ageCheck]))

        await viewModel.load()

        let selection = try #require(viewModel.loadedSelection)
        #expect(selection.items.map(\.detailURL) == [nil])
    }

    @Test
    func load_실패_실패상태() async {
        let viewModel = makeViewModel(terms: SpyTermsRepository(fetchError: .unavailable))

        await viewModel.load()

        #expect(viewModel.phase == .failed)
    }

    @Test
    func load_실패뒤다시시도_다시요청() async {
        let terms = SpyTermsRepository(fetchError: .unavailable)
        let viewModel = makeViewModel(terms: terms)
        await viewModel.load()

        await viewModel.load()

        #expect(await terms.fetchCount == 2)
    }

    /// 서버는 선택 약관을 포함한 모든 약관의 동의 여부를 요구한다. 끈 선택 항목은 빠지지 않고 false 로 간다.
    @Test
    func submit_가입_모든약관동의여부전달() async {
        let auth = SpyAuthRepository()
        let viewModel = makeViewModel(purpose: signUp, auth: auth)
        await viewModel.load()
        selectRequiredOnly(viewModel)

        await viewModel.submit()

        let expected = Terms.samples.map { TermsAgreement(termsID: $0.id, agreed: $0.isRequired) }
        #expect(await auth.signUpCalls == [SignUpCall(token: "signup-1", agreements: expected)])
    }

    @Test
    func submit_가입성공_onCompleted() async {
        let recorder = TermsCallbackRecorder()
        let viewModel = makeViewModel(purpose: signUp, recorder: recorder)
        await viewModel.load()
        viewModel.toggleAll()

        await viewModel.submit()

        #expect(recorder.completedCount == 1)
    }

    @Test
    func submit_재동의_동의저장호출() async {
        let terms = SpyTermsRepository(terms: Terms.samples)
        let auth = SpyAuthRepository()
        let viewModel = makeViewModel(purpose: .reagreement, auth: auth, terms: terms)
        await viewModel.load()
        viewModel.toggleAll()

        await viewModel.submit()

        let expected = Terms.samples.map { TermsAgreement(termsID: $0.id, agreed: true) }
        #expect(await terms.agreeCalls == [expected])
        #expect(await auth.signUpCalls.isEmpty)
    }

    @Test
    func submit_필수미동의_보내지않음() async {
        let auth = SpyAuthRepository()
        let viewModel = makeViewModel(purpose: signUp, auth: auth)
        await viewModel.load()

        await viewModel.submit()

        #expect(await auth.signUpCalls.isEmpty)
    }

    @Test(arguments: [
        (AuthError.signupTokenExpired, TermsAgreementFailure.signupExpired),
        (.alreadySignedUp, .alreadySignedUp),
    ])
    func submit_가입다시시작에러_확인하면로그인부터(error: AuthError, failure: TermsAgreementFailure) async {
        let recorder = TermsCallbackRecorder()
        let viewModel = makeViewModel(purpose: signUp, auth: SpyAuthRepository(signUpError: error), recorder: recorder)
        await viewModel.load()
        viewModel.toggleAll()
        await viewModel.submit()
        #expect(viewModel.failure == failure)

        viewModel.acknowledgeFailure()

        #expect(recorder.restartCount == 1)
        #expect(recorder.completedCount == 0)
    }

    @Test
    func submit_서버사용불가_다시시도안내만() async {
        let recorder = TermsCallbackRecorder()
        let auth = SpyAuthRepository(signUpError: .unavailable)
        let viewModel = makeViewModel(purpose: signUp, auth: auth, recorder: recorder)
        await viewModel.load()
        viewModel.toggleAll()
        await viewModel.submit()

        viewModel.acknowledgeFailure()

        #expect(recorder.restartCount == 0)
        #expect(recorder.completedCount == 0)
    }

    /// 재동의 저장 실패는 그 자리에서 다시 누르면 된다. 로그인 화면으로 보내면 재동의를 처음부터 다시 한다.
    @Test
    func submit_재동의실패_다시시도안내만() async {
        let recorder = TermsCallbackRecorder()
        let terms = SpyTermsRepository(terms: Terms.samples, agreeError: .unavailable)
        let viewModel = makeViewModel(purpose: .reagreement, terms: terms, recorder: recorder)
        await viewModel.load()
        viewModel.toggleAll()
        await viewModel.submit()
        #expect(viewModel.failure == .retryable)

        viewModel.acknowledgeFailure()

        #expect(recorder.restartCount == 0)
        #expect(recorder.completedCount == 0)
    }

    /// 재동의는 서버 로그인이 이미 세션을 만든 뒤다. 동의 없이 떠나면 세션을 끝내야 재시작 때 복원되지 않는다.
    @Test
    func leave_재동의미완료_로그아웃() async {
        let auth = SpyAuthRepository()
        let viewModel = makeViewModel(purpose: .reagreement, auth: auth)

        await viewModel.leave()

        #expect(await auth.signOutCount == 1)
    }

    @Test
    func leave_재동의완료뒤_로그아웃하지않음() async {
        let auth = SpyAuthRepository()
        let viewModel = makeViewModel(purpose: .reagreement, auth: auth)
        await viewModel.load()
        viewModel.toggleAll()
        await viewModel.submit()

        await viewModel.leave()

        #expect(await auth.signOutCount == 0)
    }

    /// 제출 중에 떠나면 로그아웃과 진행 중인 동의가 엇갈린다. 제출 결과가 세션을 정하게 둔다.
    @Test
    func leave_재동의제출중_로그아웃하지않음() async {
        let auth = SpyAuthRepository()
        let terms = SuspendingAgreeTermsRepository()
        let viewModel = makeViewModel(purpose: .reagreement, auth: auth, terms: terms)
        await viewModel.load()
        viewModel.toggleAll()
        let submit = Task { await viewModel.submit() }
        await terms.waitForAgree()

        await viewModel.leave()

        #expect(await auth.signOutCount == 0)
        await terms.resumeAgree()
        await submit.value
    }

    @Test
    func leave_가입_로그아웃하지않음() async {
        let auth = SpyAuthRepository()
        let viewModel = makeViewModel(purpose: signUp, auth: auth)

        await viewModel.leave()

        #expect(await auth.signOutCount == 0)
    }

    private func makeViewModel(
        purpose: TermsAgreementPurpose = .reagreement,
        auth: SpyAuthRepository = SpyAuthRepository(),
        terms: any TermsRepository = SpyTermsRepository(terms: Terms.samples),
        recorder: TermsCallbackRecorder = TermsCallbackRecorder()
    ) -> TermsAgreementViewModel {
        TermsAgreementViewModel(
            purpose: purpose,
            authRepository: auth,
            termsRepository: terms,
            onCompleted: { recorder.completedCount += 1 },
            onRestartSignIn: { recorder.restartCount += 1 }
        )
    }

    private func selectRequiredOnly(_ viewModel: TermsAgreementViewModel) {
        for terms in Terms.samples where terms.isRequired {
            viewModel.setSelected(true, for: String(terms.id))
        }
    }
}

private extension TermsAgreementViewModel {
    var loadedSelection: TermsAgreementSelection? {
        guard case let .loaded(selection) = phase else { return nil }
        return selection
    }
}

@MainActor
private final class TermsCallbackRecorder {
    var completedCount = 0
    var restartCount = 0
}

private struct SignUpCall: Equatable {
    let token: String
    let agreements: [TermsAgreement]
}

/// 가입·로그아웃 호출을 기록하는 `AuthRepository`. DomainTesting 의 스텁은 인자를 기록하지 않는다.
private actor SpyAuthRepository: AuthRepository {
    private let signUpError: AuthError?
    private(set) var signUpCalls: [SignUpCall] = []
    private(set) var signOutCount = 0

    init(signUpError: AuthError? = nil) {
        self.signUpError = signUpError
    }

    func signIn(with _: SocialCredential) async throws(AuthError) -> SignInResult {
        .completed
    }

    func signUp(with token: SignupToken, agreements: [TermsAgreement]) async throws(AuthError) {
        signUpCalls.append(SignUpCall(token: token.rawValue, agreements: agreements))
        if let signUpError {
            throw signUpError
        }
    }

    func signOut() async throws(AuthError) {
        signOutCount += 1
    }

    func withdraw(naverAccessToken _: String?) async throws(AuthError) {}
    func signedInProvider() async -> SocialProvider? {
        nil
    }

    func sessionStatuses() async -> AsyncStream<SessionStatus> {
        AsyncStream { $0.finish() }
    }
}

/// 약관 조회·동의 호출을 기록하는 `TermsRepository`.
private actor SpyTermsRepository: TermsRepository {
    private let terms: [Terms]
    private let fetchError: TermsError?
    private let agreeError: TermsError?
    private(set) var fetchCount = 0
    private(set) var agreeCalls: [[TermsAgreement]] = []

    init(terms: [Terms] = [], fetchError: TermsError? = nil, agreeError: TermsError? = nil) {
        self.terms = terms
        self.fetchError = fetchError
        self.agreeError = agreeError
    }

    func fetchTerms() async throws(TermsError) -> [Terms] {
        fetchCount += 1
        if let fetchError {
            throw fetchError
        }
        return terms
    }

    func agree(_ agreements: [TermsAgreement]) async throws(TermsError) {
        agreeCalls.append(agreements)
        if let agreeError {
            throw agreeError
        }
    }
}

/// `agree` 를 부르면 `resumeAgree()` 까지 돌려주지 않는다. 제출 중 상태를 만든다.
private actor SuspendingAgreeTermsRepository: TermsRepository {
    private var pending: CheckedContinuation<Void, Never>?
    private var agreeCalled: CheckedContinuation<Void, Never>?
    private var didCallAgree = false

    func fetchTerms() async throws(TermsError) -> [Terms] {
        Terms.samples
    }

    func agree(_: [TermsAgreement]) async throws(TermsError) {
        didCallAgree = true
        agreeCalled?.resume()
        agreeCalled = nil
        await withCheckedContinuation { pending = $0 }
    }

    /// `agree` 가 불릴 때까지 기다린다.
    func waitForAgree() async {
        guard !didCallAgree else { return }
        await withCheckedContinuation { agreeCalled = $0 }
    }

    func resumeAgree() {
        pending?.resume()
        pending = nil
    }
}
