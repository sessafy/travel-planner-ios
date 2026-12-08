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
    /// 이미 가입한 회원이 약관이 바뀌어 다시 동의할 때 보낸다. 마케팅 동의 여부도 이 값으로 저장된다.
    /// 필수 약관이 빠지면 `.requiredTermsNotAgreed` 를 던진다.
    /// 처음 가입할 때의 동의는 이것이 아니라 `AuthRepository.signUp(with:agreements:)` 로 보낸다.
    func agree(_ agreements: [TermsAgreement]) async throws(TermsError)
}
