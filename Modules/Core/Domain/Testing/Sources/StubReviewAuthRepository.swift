//
//  StubReviewAuthRepository.swift
//  DomainTesting
//

import Domain

/// 정해진 결과를 돌려주고 받은 아이디·비밀번호를 기록하는 `ReviewAuthRepository`. 테스트와 데모 앱이 함께 쓴다.
public actor StubReviewAuthRepository: ReviewAuthRepository {
    public private(set) var loginIDs: [String] = []
    public private(set) var passwords: [String] = []

    private let result: Result<Void, ReviewSignInError>

    public init(result: Result<Void, ReviewSignInError> = .success(())) {
        self.result = result
    }

    public func signInForReview(loginID: String, password: String) async throws(ReviewSignInError) {
        loginIDs.append(loginID)
        passwords.append(password)
        try result.get()
    }
}
