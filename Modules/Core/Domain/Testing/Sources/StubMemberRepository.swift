//
//  StubMemberRepository.swift
//  DomainTesting
//

import Domain

/// 정해진 결과를 돌려주는 `MemberRepository`.
///
/// 테스트와 데모 앱이 함께 쓴다. 모듈마다 스텁을 새로 만들지 않는다.
public struct StubMemberRepository: MemberRepository {
    private let fetchMeResult: Result<Member, MemberError>
    private let updateNicknameResult: Result<Member, MemberError>

    public init(
        fetchMeResult: Result<Member, MemberError> = .success(.sample),
        updateNicknameResult: Result<Member, MemberError> = .success(.sample)
    ) {
        self.fetchMeResult = fetchMeResult
        self.updateNicknameResult = updateNicknameResult
    }

    public func fetchMe() async throws(MemberError) -> Member {
        try fetchMeResult.get()
    }

    public func updateNickname(_: String) async throws(MemberError) -> Member {
        try updateNicknameResult.get()
    }
}
