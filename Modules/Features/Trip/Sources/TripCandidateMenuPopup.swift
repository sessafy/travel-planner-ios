//
//  TripCandidateMenuPopup.swift
//  Trip
//

import DesignSystem
import Domain
import Navigation
import SwiftUI
import TripInterface

/// 후보 행 "…" 를 누르면 뜨는 팝업(디자인 최종 3.4). 계획자가 여행지를 수정하거나 삭제한다.
///
/// 라우터 모달은 한 번에 하나라 "수정"·"삭제"는 이 팝업을 그 팝업으로 바꾼다.
public struct TripCandidateMenuPopup: View {
    /// - Parameter placeName: 제목에 쓸 장소명. 띄운 상세가 이미 읽은 값이다.
    public init(tripID: TripID, candidateID: PlaceCandidateID, placeName: String, router: any Routing) {
        self.tripID = tripID
        self.candidateID = candidateID
        self.placeName = placeName
        self.router = router
    }

    private let tripID: TripID
    private let candidateID: PlaceCandidateID
    private let placeName: String
    private let router: any Routing

    @Environment(\.theme) private var theme

    public var body: some View {
        // `AppConfirmPopupLayout` 과 같은 간격.
        VStack(alignment: .leading, spacing: theme.metrics.spacing.xl) {
            TripPopupHeader(
                title: placeName,
                message: String(localized: "이 여행지를 수정하거나 삭제할 수 있어요.", bundle: .module),
                onClose: router.dismiss
            )
            HStack(spacing: theme.metrics.spacing.sm) {
                Button(String(localized: "수정", bundle: .module)) {
                    router.present(
                        TripRoute.editCandidate(tripID: tripID, candidateID: candidateID),
                        style: .popup
                    )
                }
                .buttonStyle(.appMuted)
                Button(String(localized: "삭제", bundle: .module)) {
                    router.present(
                        TripRoute.deleteCandidate(
                            tripID: tripID,
                            candidateID: candidateID,
                            placeName: placeName
                        ),
                        style: .popup
                    )
                }
                .buttonStyle(.appDestructive)
            }
        }
    }
}
