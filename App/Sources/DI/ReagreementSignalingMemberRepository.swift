//
//  ReagreementSignalingMemberRepository.swift
//  TravelPlanner
//

import Domain

/// 내 정보 조회가 약관 미동의(`MemberError.termsNotAgreed`)로 실패하면 재동의 신호를 보내는 `MemberRepository`.
///
/// 서버는 `TERMS_NOT_AGREED` 를 내 정보 조회에서만 보낸다. 그래서 재동의 판별을 이 한 곳에 두고,
/// 다른 API(여행 등)의 403 은 이 경로를 지나지 않는다. 피처는 바뀌지 않고 에러도 그대로 받는다.
/// 신호는 `AppContainer.followTermsReagreementRequests(_:session:)` 가 받아 재동의 화면으로 보낸다.
struct ReagreementSignalingMemberRepository: MemberRepository {
    private let base: any MemberRepository
    private let requests: AsyncStream<Void>.Continuation

    /// - Parameters:
    ///   - base: 실제 저장소.
    ///   - requests: 재동의가 필요할 때 값을 보낼 곳.
    init(base: any MemberRepository, requests: AsyncStream<Void>.Continuation) {
        self.base = base
        self.requests = requests
    }

    func fetchMe() async throws(MemberError) -> Member {
        do {
            return try await base.fetchMe()
        } catch .termsNotAgreed {
            requests.yield()
            throw .termsNotAgreed
        }
    }

    /// 프로필 변경의 실패는 재동의로 보지 않는다. 명세상 이 operation 은 `TERMS_NOT_AGREED` 를 보내지 않는다.
    func updateProfile(nickname: String, profile: MemberProfile) async throws(MemberError) -> Member {
        try await base.updateProfile(nickname: nickname, profile: profile)
    }
}
