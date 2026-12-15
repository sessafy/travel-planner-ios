//
//  ReagreementSignalingMemberRepositoryTests.swift
//  TravelPlannerTests
//

import Domain
import Testing
@testable import TravelPlanner

/// 재동의 신호는 내 정보 조회의 약관 미동의에서만 나간다. 다른 실패와 프로필 변경은 신호를 보내지 않는다.
@Suite("ReagreementSignalingMemberRepository")
struct ReagreementSignalingMemberRepositoryTests {
    @Test("내 정보 조회가 약관 미동의면 같은 에러를 던지고 신호를 한 번 보낸다")
    func fetchMe_termsNotAgreed_rethrowsAndSignalsOnce() async {
        let (repository, signals) = Self.make(ResultMemberRepository(fetchMeResult: .failure(.termsNotAgreed)))

        await #expect(throws: MemberError.termsNotAgreed) {
            try await repository.fetchMe()
        }

        #expect(await signals.count() == 1)
    }

    @Test("내 정보 조회의 다른 실패는 신호를 보내지 않는다")
    func fetchMe_unavailable_doesNotSignal() async {
        let (repository, signals) = Self.make(ResultMemberRepository(fetchMeResult: .failure(.unavailable)))

        await #expect(throws: MemberError.unavailable) {
            try await repository.fetchMe()
        }

        #expect(await signals.count() == 0)
    }

    @Test("내 정보 조회가 성공하면 회원을 그대로 돌려주고 신호를 보내지 않는다")
    func fetchMe_success_returnsMemberWithoutSignal() async throws {
        let (repository, signals) = Self.make(ResultMemberRepository(fetchMeResult: .success(Fixture.member)))

        let member = try await repository.fetchMe()

        #expect(member == Fixture.member)
        #expect(await signals.count() == 0)
    }

    /// 원본이 약관 미동의를 던져도 프로필 변경은 재동의 판별 경로가 아니다.
    @Test("프로필 변경의 실패는 약관 미동의여도 신호를 보내지 않는다", arguments: [MemberError.termsNotAgreed, .unavailable])
    func updateProfile_failure_doesNotSignal(error: MemberError) async {
        let base = ResultMemberRepository(updateProfileResult: .failure(error))
        let (repository, signals) = Self.make(base)

        await #expect(throws: error) {
            try await repository.updateProfile(nickname: "a", profile: Fixture.member.profile)
        }

        #expect(await signals.count() == 0)
    }

    private static func make(
        _ base: any MemberRepository
    ) -> (ReagreementSignalingMemberRepository, SignalCounter) {
        let (stream, continuation) = AsyncStream<Void>.makeStream()
        return (
            ReagreementSignalingMemberRepository(base: base, requests: continuation),
            SignalCounter(stream: stream, continuation: continuation)
        )
    }
}

private enum Fixture {
    static let member = Member(
        id: 1,
        nickname: "여행자",
        profile: MemberProfile(color: "MINT", character: "CAT"),
        provider: .kakao
    )
}

/// 정해진 결과를 돌려주는 `MemberRepository`. App 테스트는 DomainTesting 에 의존하지 않아 여기 둔다.
private struct ResultMemberRepository: MemberRepository {
    var fetchMeResult: Result<Member, MemberError> = .success(Fixture.member)
    var updateProfileResult: Result<Member, MemberError> = .success(Fixture.member)

    func fetchMe() async throws(MemberError) -> Member {
        try fetchMeResult.get()
    }

    func updateProfile(nickname _: String, profile _: MemberProfile) async throws(MemberError) -> Member {
        try updateProfileResult.get()
    }
}

/// 지금까지 보낸 신호 수를 센다. 스트림을 끝낸 뒤 남은 값을 모두 읽는다.
private struct SignalCounter {
    let stream: AsyncStream<Void>
    let continuation: AsyncStream<Void>.Continuation

    func count() async -> Int {
        continuation.finish()
        var count = 0
        for await _ in stream {
            count += 1
        }
        return count
    }
}
