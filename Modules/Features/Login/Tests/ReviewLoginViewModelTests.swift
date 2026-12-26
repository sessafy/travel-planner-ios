//
//  ReviewLoginViewModelTests.swift
//  LoginTests
//

import Domain
import DomainTesting
@testable import Login
import Testing

@MainActor
@Suite("심사용 로그인 ViewModel")
struct ReviewLoginViewModelTests {
    @Test("성공하면 로그인을 알린다")
    func signIn_success_callsOnSignedIn() async {
        var signedInCount = 0
        let viewModel = ReviewLoginViewModel(repository: StubReviewAuthRepository()) { signedInCount += 1 }
        viewModel.loginID = "id"
        viewModel.password = "pw"

        await viewModel.signIn()

        #expect(signedInCount == 1)
        #expect(viewModel.failure == nil)
        #expect(!viewModel.isSigningIn)
    }

    @Test("실패는 종류에 맞는 안내로 바꾸고 로그인을 알리지 않는다", arguments: [
        (ReviewSignInError.rejected, ReviewLoginFailure.rejected),
        (.unavailable, .retryable),
    ])
    func signIn_failure_showsMatchingFailure(error: ReviewSignInError, expected: ReviewLoginFailure) async {
        var signedInCount = 0
        let repository = StubReviewAuthRepository(result: .failure(error))
        let viewModel = ReviewLoginViewModel(repository: repository) { signedInCount += 1 }
        viewModel.loginID = "id"
        viewModel.password = "pw"

        await viewModel.signIn()

        #expect(viewModel.failure == expected)
        #expect(signedInCount == 0)
    }

    @Test("하나라도 비어 있으면 보내지 않는다", arguments: [("", "pw"), ("  ", "pw"), ("id", "")])
    func signIn_emptyInput_doesNotSend(loginID: String, password: String) async {
        let repository = StubReviewAuthRepository()
        let viewModel = ReviewLoginViewModel(repository: repository, onSignedIn: {})
        viewModel.loginID = loginID
        viewModel.password = password

        await viewModel.signIn()

        #expect(!viewModel.canSubmit)
        #expect(await repository.loginIDs.isEmpty)
    }

    @Test("아이디의 앞뒤 공백만 빼고 비밀번호는 그대로 보낸다")
    func signIn_paddedInput_trimsOnlyLoginID() async {
        let repository = StubReviewAuthRepository()
        let viewModel = ReviewLoginViewModel(repository: repository, onSignedIn: {})
        viewModel.loginID = " id\n"
        viewModel.password = " pw "

        await viewModel.signIn()

        #expect(await repository.loginIDs == ["id"])
        #expect(await repository.passwords == [" pw "])
    }
}
