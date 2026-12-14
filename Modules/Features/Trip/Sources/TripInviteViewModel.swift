//
//  TripInviteViewModel.swift
//  Trip
//

import Domain
import Observation

/// 계획자 초대 화면의 상태. 여행 상세에서 초대 코드·인원을 읽어 링크를 만든다(결정 I9).
@MainActor
@Observable
public final class TripInviteViewModel {
    /// - Parameter inviteLinkScheme: 초대 링크의 커스텀 스킴. App 이 Info.plist 값을 넘긴다.
    public init(id: TripID, tripRepository: any TripRepository, inviteLinkScheme: String) {
        self.id = id
        self.tripRepository = tripRepository
        self.inviteLinkScheme = inviteLinkScheme
    }

    public let id: TripID
    public private(set) var state: TripInviteLoadState = .loading

    @ObservationIgnored private let tripRepository: any TripRepository
    @ObservationIgnored private let inviteLinkScheme: String

    /// 화면이 나타날 때와 "다시 시도" 에서 부른다.
    public func load() async {
        state = .loading
        let result: Result<TripDetail, TripError>
        do {
            result = try await .success(tripRepository.fetchTrip(id: id))
        } catch {
            result = .failure(error)
        }
        // 화면이 사라져 취소됐으면 결과를 버린다. 취소도 `.unavailable` 로 오므로 실패 화면을 그리면 안 된다.
        guard !Task.isCancelled else { return }
        switch result {
        case let .success(detail):
            state = .loaded(TripInviteViewState(detail: detail, scheme: inviteLinkScheme))
        case let .failure(error):
            state = .failed(error)
        }
    }
}
