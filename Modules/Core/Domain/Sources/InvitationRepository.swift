//
//  InvitationRepository.swift
//  Domain
//

/// 초대 저장소.
///
/// Domain 은 프로토콜만 선언한다. 구현은 Data 의 `RemoteTripRepository` 가 `TripRepository` 와 함께 채택한다
/// (같은 인스턴스라 참여 알림이 `TripRepository.tripChanges()` 로 간다).
/// 테스트·데모용 스텁은 DomainTesting 의 `StubInvitationRepository` 다.
public protocol InvitationRepository: Sendable {
    /// 초대 링크·코드로 여행을 미리 본다. 멤버가 아니어도 볼 수 있다.
    func previewInvitation(code: String) async throws(InvitationError) -> InvitationPreview
    /// 여행에 참여한다. 이미 멤버면 실패 없이 그 여행을 돌려준다.
    /// 성공하면 `TripRepository.tripChanges()` 에 `.joined` 가 온다.
    func joinTrip(code: String) async throws(InvitationError) -> TripDetail
}
