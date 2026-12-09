//
//  SpyMemberRepository.swift
//  DomainTesting
//

import Domain

/// 결과를 주입하고 호출 인자를 기록하는 `MemberRepository`.
///
/// 보낸 값을 확인해야 하는 테스트가 쓴다. 결과만 필요하면 `StubMemberRepository` 를 쓴다.
public actor SpyMemberRepository: MemberRepository {
    /// `updateProfile(nickname:profile:)` 한 번의 인자.
    public struct ProfileUpdate: Equatable, Sendable {
        public let nickname: String
        public let profile: MemberProfile

        public init(nickname: String, profile: MemberProfile) {
            self.nickname = nickname
            self.profile = profile
        }
    }

    public private(set) var fetchMeCount = 0
    public private(set) var profileUpdates: [ProfileUpdate] = []
    public private(set) var marketingAgreements: [Bool] = []

    private var fetchMeResult: Result<Member, MemberError>
    private var updateProfileResult: Result<Member, MemberError>
    private var updateMarketingAgreementResult: Result<Member, MemberError>
    private var isHoldingUpdates = false
    private var heldUpdates: [CheckedContinuation<Void, Never>] = []
    private var isHoldingFetchMe = false
    private var heldFetchMe: [CheckedContinuation<Void, Never>] = []

    /// `holdFetchMe()` 뒤 응답을 기다리며 멈춰 있는 `fetchMe()` 호출 수.
    public var heldFetchMeCount: Int {
        heldFetchMe.count
    }

    /// `hold()` 뒤 응답을 기다리며 멈춰 있는 저장 호출 수.
    public var heldUpdateCount: Int {
        heldUpdates.count
    }

    public init(
        fetchMeResult: Result<Member, MemberError> = .success(.sample),
        updateProfileResult: Result<Member, MemberError> = .success(.sample),
        updateMarketingAgreementResult: Result<Member, MemberError> = .success(.sample)
    ) {
        self.fetchMeResult = fetchMeResult
        self.updateProfileResult = updateProfileResult
        self.updateMarketingAgreementResult = updateMarketingAgreementResult
    }

    public func setFetchMeResult(_ result: Result<Member, MemberError>) {
        fetchMeResult = result
    }

    public func setUpdateProfileResult(_ result: Result<Member, MemberError>) {
        updateProfileResult = result
    }

    public func setUpdateMarketingAgreementResult(_ result: Result<Member, MemberError>) {
        updateMarketingAgreementResult = result
    }

    /// 이후 `updateProfile`·`updateMarketingAgreement` 가 `release()` 까지 응답하지 않게 한다.
    /// 저장 중 상태를 확인하는 테스트가 쓴다.
    public func hold() {
        isHoldingUpdates = true
    }

    /// 멈춰 둔 저장 호출을 모두 응답하게 하고, 이후 호출은 바로 응답한다.
    public func release() {
        isHoldingUpdates = false
        let held = heldUpdates
        heldUpdates = []
        held.forEach { $0.resume() }
    }

    /// 이후 `fetchMe()` 가 `releaseFetchMe()` 까지 응답하지 않게 한다. 결과는 호출 시점의 값으로 정해진다.
    /// 늦게 도착한 응답을 흉내 내는 테스트가 쓴다.
    public func holdFetchMe() {
        isHoldingFetchMe = true
    }

    /// 멈춰 둔 `fetchMe()` 호출을 모두 응답하게 하고, 이후 호출은 바로 응답한다.
    public func releaseFetchMe() {
        isHoldingFetchMe = false
        let held = heldFetchMe
        heldFetchMe = []
        held.forEach { $0.resume() }
    }

    public func fetchMe() async throws(MemberError) -> Member {
        fetchMeCount += 1
        let result = fetchMeResult
        if isHoldingFetchMe {
            await withCheckedContinuation { heldFetchMe.append($0) }
        }
        return try result.get()
    }

    public func updateProfile(nickname: String, profile: MemberProfile) async throws(MemberError) -> Member {
        profileUpdates.append(ProfileUpdate(nickname: nickname, profile: profile))
        await waitIfHolding()
        return try updateProfileResult.get()
    }

    public func updateMarketingAgreement(_ agreed: Bool) async throws(MemberError) -> Member {
        marketingAgreements.append(agreed)
        await waitIfHolding()
        return try updateMarketingAgreementResult.get()
    }

    private func waitIfHolding() async {
        guard isHoldingUpdates else { return }
        await withCheckedContinuation { heldUpdates.append($0) }
    }
}
