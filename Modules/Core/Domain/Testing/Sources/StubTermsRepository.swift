//
//  StubTermsRepository.swift
//  DomainTesting
//

import Domain

/// 정해진 결과를 돌려주는 `TermsRepository`.
///
/// 테스트와 데모 앱이 함께 쓴다. 모듈마다 스텁을 새로 만들지 않는다.
public struct StubTermsRepository: TermsRepository {
    private let fetchTermsResult: Result<[Terms], TermsError>
    private let agreeResult: Result<Void, TermsError>

    public init(
        fetchTermsResult: Result<[Terms], TermsError> = .success(Terms.samples),
        agreeResult: Result<Void, TermsError> = .success(())
    ) {
        self.fetchTermsResult = fetchTermsResult
        self.agreeResult = agreeResult
    }

    public func fetchTerms() async throws(TermsError) -> [Terms] {
        try fetchTermsResult.get()
    }

    public func agree(_: [TermsAgreement]) async throws(TermsError) {
        try agreeResult.get()
    }
}
