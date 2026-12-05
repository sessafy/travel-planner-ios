//
//  TermsRepository.swift
//  Domain
//

/// 약관 저장소.
///
/// Domain 은 프로토콜만 선언한다. 구현은 Data 의 `RemoteTermsRepository`,
/// 테스트·데모용 스텁은 DomainTesting 의 `StubTermsRepository` 다.
public protocol TermsRepository: Sendable {
    /// 동의를 받을 약관 목록. 로그인 전에도 부를 수 있다.
    func fetchTerms() async throws(TermsError) -> [Terms]
    /// 약관 동의를 보낸다. 필수 약관이 빠지면 `.requiredTermsNotAgreed` 를 던진다.
    func agree(_ agreements: [TermsAgreement]) async throws(TermsError)
}
