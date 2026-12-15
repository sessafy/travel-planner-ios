//
//  MemberRepositories.swift
//  TravelPlanner
//

import Domain

/// 회원 저장소 묶음. 화면이 쓰는 저장소(재동의 신호를 보냄)와 탈퇴가 쓰는 저장소(신호 없음), 신호 스트림을 함께 든다.
///
/// 둘을 나눠 두는 이유: 탈퇴하려는 사람에게 약관 동의를 요구하지 않는다(서버는 약관 동의 전 탈퇴를 허용한다).
/// 어느 화면이 어느 쪽을 받는지는 화면 생성 함수가 정하고, 탈퇴는 `AppContainer.makeWithdrawViewModel` 이
/// `unsignaled` 를 고른다(`AppContainerWithdrawWiringTests` 가 고정한다).
struct MemberRepositories {
    /// 내 정보 조회가 약관 미동의로 실패하면 `reagreementRequests` 에 알린다(`ReagreementSignalingMemberRepository`).
    /// 홈·마이·프로필 변경이 쓴다.
    let signaling: any MemberRepository
    /// 재동의 신호를 보내지 않는 원래 저장소. **탈퇴 외에는 쓰지 않는다.** 다른 화면이 쓰면 약관이 바뀐 회원이
    /// 재동의 없이 실패 화면에 머문다.
    let unsignaled: any MemberRepository
    /// 탭을 보는 중 약관 재동의가 필요해졌다는 신호.
    ///
    /// 스트림 하나를 앱 수명 동안 공유하므로 소비자는 `RootView` 의 `.task` 하나뿐이어야 한다.
    /// 순회하던 Task 가 취소되면 `AsyncStream` 이 끝나 이후 신호가 모두 사라진다. 그래서 다시 시작될 수 없는
    /// 루트(`WindowGroup` 의 첫 화면)에서 한 번만 구독한다(`AppContainer.followTermsReagreementRequests`).
    let reagreementRequests: AsyncStream<Void>

    /// - Parameters:
    ///   - base: 실제 저장소.
    ///   - requests: 신호를 주고받을 스트림. 기본값은 최신 하나만 남긴다. 신호가 여러 번 와도 재동의 화면은 한 번만 뜨면 되고,
    ///     소비자가 늦게 시작해도 하나는 남는다. 테스트는 신호를 모두 세려고 버퍼 제한이 없는(`.unbounded`) 스트림을 넘긴다.
    init(
        base: any MemberRepository,
        requests: (stream: AsyncStream<Void>, continuation: AsyncStream<Void>.Continuation)
            = AsyncStream<Void>.makeStream(bufferingPolicy: .bufferingNewest(1))
    ) {
        signaling = ReagreementSignalingMemberRepository(base: base, requests: requests.continuation)
        unsignaled = base
        reagreementRequests = requests.stream
    }
}
