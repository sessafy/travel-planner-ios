//
//  RemoteTripRepository+Invitation.swift
//  Data
//

import Domain
import Networking

/// 초대 미리보기·참여. 같은 인스턴스가 `TripRepository` 와 함께 채택해 참여 알림을 `tripChanges()` 로 보낸다.
///
/// 404·409·410 은 status 하나에 code 하나라 code 로 가르지 않는다.
/// 참여 출력에는 410 이 문서화돼 있지 않아 `.undocumented(statusCode: 410)` 로 온다.
extension RemoteTripRepository: InvitationRepository {
    public func previewInvitation(code: String) async throws(InvitationError) -> InvitationPreview {
        let output: Operations.PreviewInvitation.Output
        do {
            output = try await client.previewInvitation(path: .init(inviteCode: code))
        } catch {
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        switch output {
        case let .ok(ok):
            guard let response = try? ok.body.json else {
                throw .unavailable
            }
            return try response.toDomain()
        case .notFound:
            throw .notFound
        case .gone:
            throw .tripDeleted
        case .undocumented:
            throw .unavailable
        }
    }

    public func joinTrip(code: String) async throws(InvitationError) -> TripDetail {
        let output: Operations.JoinTrip.Output
        do {
            output = try await client.joinTrip(path: .init(inviteCode: code))
        } catch {
            reporter.reportNetworkFailure(error)
            throw .unavailable
        }

        let detail: TripDetail
        switch output {
        case let .ok(ok):
            guard let response = try? ok.body.json, let converted = try? response.toDomain() else {
                throw .unavailable
            }
            detail = converted
        case .notFound:
            throw .notFound
        case .conflict:
            throw .tripFull
        case .undocumented(statusCode: InvitationStatus.gone, _):
            throw .tripDeleted
        case .unauthorized, .undocumented:
            throw .unavailable
        }

        await hub.send(.joined(detail.id))
        return detail
    }
}

private enum InvitationStatus {
    /// 410 TRIP_DELETED. 참여 출력에 문서화돼 있지 않다.
    static let gone = 410
}
