//
//  TripCandidateMenuPopup.swift
//  Trip
//

import DesignSystem
import Navigation
import SwiftUI
import TripInterface

/// 후보 행 "…" 를 누르면 뜨는 팝업(디자인 최종 3.4). 계획자가 여행지를 수정하거나 삭제한다.
///
/// 라우터 모달은 한 번에 하나라 "수정"·"삭제"는 이 팝업을 그 팝업으로 바꾼다.
public struct TripCandidateMenuPopup: View {
    /// 화면이 처음 나타날 때의 `viewModel` 을 화면 수명 동안 쓴다.
    public init(viewModel: TripCandidateMenuViewModel, router: any Routing) {
        _viewModel = State(initialValue: viewModel)
        self.router = router
    }

    @State private var viewModel: TripCandidateMenuViewModel
    private let router: any Routing

    @Environment(\.theme) private var theme

    public var body: some View {
        // `AppConfirmPopupLayout` 과 같은 간격.
        VStack(alignment: .leading, spacing: theme.metrics.spacing.xl) {
            TripPopupHeader(
                title: viewModel.title,
                message: String(localized: "이 여행지를 수정하거나 삭제할 수 있어요.", bundle: .module),
                onClose: router.dismiss
            )
            HStack(spacing: theme.metrics.spacing.sm) {
                Button(String(localized: "수정", bundle: .module)) {
                    router.present(
                        TripRoute.editCandidate(tripID: viewModel.tripID, candidateID: viewModel.candidateID),
                        style: .popup
                    )
                }
                .buttonStyle(.appMuted)
                Button(String(localized: "삭제", bundle: .module)) {
                    router.present(
                        TripRoute.deleteCandidate(tripID: viewModel.tripID, candidateID: viewModel.candidateID),
                        style: .popup
                    )
                }
                .buttonStyle(.appDestructive)
            }
        }
        .task { await viewModel.load() }
    }
}
